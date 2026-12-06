import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:budgie/data/infrastructure/services/budgie_api_client.dart';
import 'package:budgie/data/infrastructure/services/expense_extraction_service_impl.dart';
import 'package:budgie/domain/services/expense_extraction_service.dart';
import '../helpers/test_fakes.dart';

void main() {
  group('ExpenseExtractionServiceImpl & ExpenseExtractionDomainService', () {
    test('classifyNotification matches MYR/RM/currency + payment context including uppercase source/package',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: true);
      final apiClient = BudgieApiClient(
        client: MockClient((_) async => http.Response('{}', 200)),
        connectivityService: connectivity,
      );
      final service = ExpenseExtractionServiceImpl(
        apiClient: apiClient,
        connectivityService: connectivity,
      );

      // Currency + payment keyword in content
      expect(
        await service.classifyNotification(
          title: 'Payment Alert',
          content: 'You paid RM15.50 at Cafe',
        ),
        isTrue,
      );

      // Amount + uppercase source/packageName regression test
      expect(
        await service.classifyNotification(
          title: 'Spend',
          content: 'MYR 25.00 at Store',
          source: 'BANK',
          packageName: 'COM.MAYBANK.WALLET',
        ),
        isTrue,
      );

      // Dollar amount with debit keyword
      expect(
        await service.classifyNotification(
          title: 'Card Debit',
          content: 'Charged \$9.99',
        ),
        isTrue,
      );

      // Non-payment message rejected
      expect(
        await service.classifyNotification(
          title: 'Weather Update',
          content: 'Sunny 32 degrees today',
        ),
        isFalse,
      );

      // Payment keyword without amount rejected
      expect(
        await service.classifyNotification(
          title: 'Bank promo',
          content: 'Earn cashback with your card!',
        ),
        isFalse,
      );
    });

    test(
        'extractExpenseDetails handles empty text, offline, success:false, flat & nested responses, and unknown fallback',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: true);
      late Map<String, dynamic> capturedRequest;
      var mode = 'nested';

      final apiClient = BudgieApiClient(
        client: MockClient((request) async {
          capturedRequest = jsonDecode(request.body) as Map<String, dynamic>;
          switch (mode) {
            case 'nested':
              return http.Response(
                jsonEncode({
                  'success': true,
                  'extraction_result': {
                    'amount': 18.9,
                    'currency': 'MYR',
                    'merchant': 'Village Park',
                    'payment_method': 'eWallet',
                    'suggested_category': 'food',
                    'confidence': 0.92,
                  },
                }),
                200,
              );
            case 'flat':
              return http.Response(
                jsonEncode({
                  'success': true,
                  'amount': 42.0,
                  'currency': 'MYR',
                  'merchantName': 'Petronas',
                  'paymentMethod': 'card',
                  'suggestedCategory': 'transportation',
                  'confidence': 0.88,
                }),
                200,
              );
            default:
              return http.Response(
                jsonEncode({'success': false, 'error_message': 'not an expense'}),
                200,
              );
          }
        }),
        connectivityService: connectivity,
      );

      final impl = ExpenseExtractionServiceImpl(
        apiClient: apiClient,
        connectivityService: connectivity,
      );

      // Empty text -> null
      expect(
        await impl.extractExpenseDetails(
          title: '  ',
          content: '',
          source: 'app',
          availableCategories: ['food'],
        ),
        isNull,
      );

      // Offline -> null
      connectivity.setConnected(false);
      expect(
        await impl.extractExpenseDetails(
          title: 'Paid',
          content: 'RM10',
          source: 'app',
          availableCategories: ['food'],
        ),
        isNull,
      );

      // Nested + default unknown source/package_name
      connectivity.setConnected(true);
      mode = 'nested';
      final nestedResult = await impl.extractExpenseDetails(
        title: 'Paid RM18.90',
        content: 'Village Park',
        source: '  ',
        packageName: null,
        availableCategories: ['food'],
      );
      expect(capturedRequest['source'], 'unknown');
      expect(capturedRequest['package_name'], 'unknown');
      expect(nestedResult?.merchantName, 'Village Park');
      expect(nestedResult?.parsedAmount, 18.9);

      // Flat response
      mode = 'flat';
      final flatResult = await impl.extractExpenseDetails(
        title: 'Paid RM42',
        content: 'Petronas',
        source: 'bank',
        packageName: 'com.bank',
        availableCategories: ['transportation'],
      );
      expect(flatResult?.merchantName, 'Petronas');
      expect(flatResult?.paymentMethod, 'card');

      // success: false -> null
      mode = 'fail';
      expect(
        await impl.extractExpenseDetails(
          title: 'Paid RM10',
          content: 'Test',
          source: 'bank',
          availableCategories: ['food'],
        ),
        isNull,
      );
    });

    test(
        'ExpenseExtractionDomainService validates confidence >= 0.5, essential data, and propagates eventId',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: true);
      var confidence = 0.45;
      dynamic amount = 25.0;
      String? merchant = 'Starbucks';

      final apiClient = BudgieApiClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'success': true,
                'amount': amount,
                'currency': 'MYR',
                'merchant': merchant,
                'confidence': confidence,
              }),
              200,
            )),
        connectivityService: connectivity,
      );
      final extractionImpl = ExpenseExtractionServiceImpl(
        apiClient: apiClient,
        connectivityService: connectivity,
      );
      final fakeNotifications = FakeNotificationService();
      final domainService = ExpenseExtractionDomainService(
        extractionService: extractionImpl,
        notificationService: fakeNotifications,
        apiClient: apiClient,
      );

      // Low confidence rejected
      expect(
        await domainService.extractExpenseDetails(
          title: 'Payment RM25',
          content: 'Starbucks',
          source: 'bank',
        ),
        isNull,
      );
      expect(fakeNotifications.sent, isEmpty);

      // Missing essential data rejected
      confidence = 0.9;
      amount = null;
      merchant = 'Unknown';
      expect(
        await domainService.extractExpenseDetails(
          title: 'Payment RM25',
          content: 'Something',
          source: 'bank',
        ),
        isNull,
      );

      // Valid extraction sends notification with exact eventId
      amount = 25.0;
      merchant = 'Starbucks';
      final valid = await domainService.processNotification(
        title: 'Card Payment',
        content: 'Paid RM25.00 at Starbucks',
        source: 'bank',
        packageName: 'com.bank',
        eventId: 'evt-42',
      );
      expect(valid, isNotNull);
      expect(fakeNotifications.sent.length, 1);
      expect(fakeNotifications.sent.single.detectionId, 'evt-42');
    });
  });
}
