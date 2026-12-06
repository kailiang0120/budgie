import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:budgie/data/infrastructure/services/budgie_api_client.dart';
import 'package:budgie/data/models/budget_reallocation_models.dart';
import 'package:budgie/data/models/exceptions.dart';
import 'package:budgie/data/models/expense_detection_models.dart';
import 'package:budgie/data/models/spending_behavior_models.dart';
import 'package:budgie/domain/entities/category.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/entities/recurring_expense.dart';
import '../helpers/test_fakes.dart';

void main() {
  group('BudgieApiClient & FastAPI DTO contracts', () {
    test('throws NO_CONNECTIVITY when offline without calling HTTP client',
        () async {
      var called = false;
      final client = BudgieApiClient(
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
        connectivityService: FakeConnectivityService(initialConnected: false),
      );

      await expectLater(
        client.extractExpenseFromNotification(
          request: NotificationApiRequest(
            title: 'Payment',
            content: 'RM10 at Cafe',
            timestamp: DateTime(2026, 12, 1),
          ),
        ),
        throwsA(
          isA<AIApiException>()
              .having((e) => e.code, 'code', 'NO_CONNECTIVITY'),
        ),
      );
      expect(called, isFalse);
    });

    test(
        'NotificationApiRequest defaults null/blank source & package_name and Response parses camelCase + snake_case',
        () async {
      final nullReq = NotificationApiRequest(
        title: 'Paid RM12.50',
        content: 'Spent at Grab',
        timestamp: DateTime(2026, 12, 1, 9, 30),
        source: '   ',
        packageName: null,
      );
      final json = nullReq.toJson();
      expect(json['source'], 'unknown');
      expect(json['package_name'], 'unknown');

      final camelResp = NotificationApiResponse.fromJson({
        'amount': 12.5,
        'currency': 'MYR',
        'merchant': 'Grab',
        'paymentMethod': 'eWallet',
        'suggestedCategory': 'transportation',
        'confidence': 0.91,
        'success': true,
        'errorMessage': null,
      });
      expect(camelResp.paymentMethod, 'eWallet');
      expect(camelResp.suggestedCategory, 'transportation');

      final snakeResp = NotificationApiResponse.fromJson({
        'amount': 8,
        'currency': 'MYR',
        'merchant': 'Mamak',
        'payment_method': 'cash',
        'suggested_category': 'food',
        'confidence': 0.85,
        'success': false,
        'error_message': 'low confidence',
      });
      expect(snakeResp.paymentMethod, 'cash');
      expect(snakeResp.suggestedCategory, 'food');
      expect(snakeResp.errorMessage, 'low confidence');
    });

    test(
        'AnalysisExpenseData and ReallocationExpenseData serialize dayOfWeek as int while RecurringDetails.toJson preserves displayName',
        () {
      final details = RecurringDetails(
        frequency: RecurringFrequency.weekly,
        dayOfWeek: DayOfWeek.friday,
      );
      expect(details.toJson()['dayOfWeek'], 'Friday');
      expect(details.toApiJson()['dayOfWeek'], 5);

      final expense = Expense(
        id: 'e1',
        remark: 'Gym',
        amount: 50,
        date: DateTime(2026, 12, 4),
        category: Category.others,
        method: PaymentMethod.card,
        recurringDetails: details,
      );
      final analysisJson = AnalysisExpenseData.fromExpense(expense).toJson();
      final reallocationJson =
          ReallocationExpenseData.fromExpense(expense).toJson();
      expect(analysisJson['recurringDetails']['dayOfWeek'], 5);
      expect(reallocationJson['recurringDetails']['dayOfWeek'], 5);
    });

    test('parses string detail, list detail (including non-Map), and HTML 502/503 errors',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: true);

      // String detail
      final stringErrClient = BudgieApiClient(
        client: MockClient(
          (_) async => http.Response(jsonEncode({'detail': 'Bad input'}), 400),
        ),
        connectivityService: connectivity,
      );
      await expectLater(
        stringErrClient.extractExpenseFromNotification(
          request: NotificationApiRequest(
            title: 'T',
            content: 'C',
            timestamp: DateTime(2026, 12, 1),
          ),
        ),
        throwsA(
          isA<AIApiException>()
              .having((e) => e.message, 'message', 'Bad input')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );

      // List detail with Map and non-Map items
      final listErrClient = BudgieApiClient(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'detail': [
                {'msg': 'field required'},
                'plain error string',
              ],
            }),
            422,
          ),
        ),
        connectivityService: connectivity,
      );
      await expectLater(
        listErrClient.extractExpenseFromNotification(
          request: NotificationApiRequest(
            title: 'T',
            content: 'C',
            timestamp: DateTime(2026, 12, 1),
          ),
        ),
        throwsA(
          isA<AIApiException>()
              .having((e) => e.message, 'message',
                  'field required, plain error string')
              .having((e) => e.statusCode, 'statusCode', 422),
        ),
      );

      // Non-JSON HTML 503 preserves statusCode 503
      final htmlErrClient = BudgieApiClient(
        client: MockClient(
          (_) async => http.Response('<html><body>503 Bad Gateway</body></html>', 503),
        ),
        connectivityService: connectivity,
      );
      await expectLater(
        htmlErrClient.extractExpenseFromNotification(
          request: NotificationApiRequest(
            title: 'T',
            content: 'C',
            timestamp: DateTime(2026, 12, 1),
          ),
        ),
        throwsA(
          isA<AIApiException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.code, 'code', 'API_ERROR'),
        ),
      );
    });

    test('maps TimeoutException and SocketException and aggregates checkServicesHealth()',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: true);

      final timeoutClient = BudgieApiClient(
        client: MockClient((_) => throw TimeoutException('slow')),
        connectivityService: connectivity,
      );
      await expectLater(
        timeoutClient.extractExpenseFromNotification(
          request: NotificationApiRequest(
            title: 'T',
            content: 'C',
            timestamp: DateTime(2026, 12, 1),
          ),
        ),
        throwsA(isA<AIApiException>().having((e) => e.code, 'code', 'TIMEOUT')),
      );

      final socketClient = BudgieApiClient(
        client: MockClient((_) => throw const SocketException('unreachable')),
        connectivityService: connectivity,
      );
      await expectLater(
        socketClient.extractExpenseFromNotification(
          request: NotificationApiRequest(
            title: 'T',
            content: 'C',
            timestamp: DateTime(2026, 12, 1),
          ),
        ),
        throwsA(
          isA<AIApiException>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
        ),
      );

      final healthClient = BudgieApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/expense-detection/health')) {
            return http.Response(jsonEncode({'status': 'healthy'}), 200);
          }
          if (request.url.path.endsWith('/budget-reallocation/health')) {
            return http.Response(jsonEncode({'status': 'healthy'}), 200);
          }
          if (request.url.path.endsWith('/spending-behavior/health')) {
            return http.Response(jsonEncode({'status': 'degraded'}), 200);
          }
          return http.Response('{}', 404);
        }),
        connectivityService: connectivity,
      );

      final health = await healthClient.checkServicesHealth();
      expect(health, {
        'expense_detection': true,
        'budget_reallocation': true,
        'spending_behavior': false,
      });
    });
  });
}
