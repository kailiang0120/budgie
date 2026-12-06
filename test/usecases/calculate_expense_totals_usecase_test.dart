import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/data/infrastructure/services/settings_service.dart';
import 'package:budgie/domain/entities/category.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/usecase/expense/calculate_expense_totals_usecase.dart';
import '../helpers/test_fakes.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CalculateExpenseTotalsUseCase', () {
    test('calculates multi-currency totals, invalidates cache on category edit or currency change, and resets on empty',
        () async {
      var httpCalls = 0;
      final now = DateTime(2026, 12, 6, 10, 0);
      final currencyService = CurrencyConversionService(
        client: MockClient((_) async {
          httpCalls++;
          return http.Response(
            jsonEncode({
              'base_currency': 'MYR',
              'effective_date': '2026-12-06',
              'stale': false,
              'rates': {'USD': 0.25, 'SGD': 0.50},
            }),
            200,
          );
        }),
        now: () => now,
      );

      final storage = FakeSettingsStorage(initialCurrency: 'MYR');
      final settings = SettingsService(
        storage: storage,
        permissionHandler: FakePermissionHandlerService(),
        notificationListenerService: FakeNotificationListenerService(),
        initializeExpenseExtraction: () async {},
      );
      await settings.loadPersistedSettings();

      final useCase = CalculateExpenseTotalsUseCase(
        settingsService: settings,
        currencyConversionService: currencyService,
      );

      final foodExpense = Expense(
        id: '1',
        remark: 'Cafe',
        amount: 100,
        date: DateTime(2026, 12, 1),
        category: Category.food,
        method: PaymentMethod.cash,
        currency: 'MYR',
      );
      final usdTravel = Expense(
        id: '2',
        remark: 'Flight',
        amount: 50, // 50 USD = 200 MYR
        date: DateTime(2026, 12, 2),
        category: Category.travel,
        method: PaymentMethod.card,
        currency: 'USD',
      );

      final list = [foodExpense, usdTravel];
      expect(await useCase.getTotalExpenses(list), 300.0);
      expect(await useCase.getCategoryTotals(list), {
        'food': 100.0,
        'travel': 200.0,
      });
      expect(httpCalls, 1);

      // Regression test: changing only expense category MUST invalidate cache
      final editedList = [
        foodExpense.copyWith(category: Category.entertainment),
        usdTravel,
      ];
      expect(await useCase.getCategoryTotals(editedList), {
        'entertainment': 100.0,
        'travel': 200.0,
      });

      // Currency change invalidates cache -> totals in USD: 100 MYR = 25 USD + 50 USD = 75 USD
      await settings.updateCurrency('USD');
      expect(await useCase.getTotalExpenses(editedList), 75.0);

      // Empty list resets cache
      expect(await useCase.getTotalExpenses([]), 0.0);
      expect(await useCase.getCategoryTotals([]), isEmpty);
    });

    test('throws CurrencyConversionException when exchange rate is missing',
        () async {
      final now = DateTime(2026, 12, 6, 10, 0);
      final currencyService = CurrencyConversionService(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'base_currency': 'MYR',
                'effective_date': '2026-12-06',
                'stale': false,
                'rates': {'USD': 0.25},
              }),
              200,
            )),
        now: () => now,
      );
      final settings = SettingsService(
        storage: FakeSettingsStorage(initialCurrency: 'MYR'),
        permissionHandler: FakePermissionHandlerService(),
        notificationListenerService: FakeNotificationListenerService(),
        initializeExpenseExtraction: () async {},
      );
      final useCase = CalculateExpenseTotalsUseCase(
        settingsService: settings,
        currencyConversionService: currencyService,
      );

      await expectLater(
        useCase.getTotalExpenses([
          Expense(
            id: '1',
            remark: 'Unknown FX',
            amount: 50,
            date: DateTime(2026, 12, 1),
            category: Category.others,
            method: PaymentMethod.card,
            currency: 'GBP',
          ),
        ]),
        throwsA(isA<CurrencyConversionException>()),
      );
    });
  });
}
