import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/domain/entities/budget.dart';
import 'package:budgie/domain/entities/category.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/services/budget_calculation_service.dart';
import 'package:budgie/domain/usecase/budget/calculate_budget_remaining_usecase.dart';
import 'package:budgie/domain/usecase/budget/convert_budget_currency_usecase.dart';
import 'package:budgie/domain/usecase/budget/refresh_budget_usecase.dart';
import '../helpers/test_fakes.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  CurrencyConversionService makeCurrencyService({bool fail = false}) {
    final now = DateTime(2026, 12, 6, 10, 0);
    return CurrencyConversionService(
      client: MockClient((_) async {
        if (fail) return http.Response('fail', 500);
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
  }

  group('Budget currency conversion, remaining, and refresh use cases', () {
    test('CalculateBudgetRemainingUseCase handles mixed-currency expenses and throws when rate missing',
        () async {
      final currencyService = makeCurrencyService();
      final budgetCalc = BudgetCalculationService(currencyService: currencyService);
      final useCase = CalculateBudgetRemainingUseCase(
        currencyConversionService: currencyService,
        budgetCalculationService: budgetCalc,
      );

      final budget = Budget(
        total: 1000,
        left: 1000,
        categories: {
          'food': CategoryBudget(budget: 600, left: 600),
          'travel': CategoryBudget(budget: 400, left: 400),
        },
        saving: 0,
        currency: 'MYR',
      );

      final expenses = [
        Expense(
          id: '1',
          remark: 'Local food',
          amount: 100,
          date: DateTime(2026, 12, 1),
          category: Category.food,
          method: PaymentMethod.cash,
          currency: 'MYR',
        ),
        Expense(
          id: '2',
          remark: 'Hotel USD',
          amount: 25, // 25 USD -> 100 MYR (rate MYR->USD 0.25 => USD->MYR 4.0)
          date: DateTime(2026, 12, 2),
          category: Category.travel,
          method: PaymentMethod.card,
          currency: 'USD',
        ),
      ];

      final updated = await useCase.execute(budget, expenses);
      expect(updated.left, 800.0);
      expect(updated.categories['food']!.left, 500.0);
      expect(updated.categories['travel']!.left, 300.0);

      // Missing rate (JPY not in rates) throws CurrencyConversionException
      await expectLater(
        useCase.execute(budget, [
          Expense(
            id: '3',
            remark: 'Sushi',
            amount: 1000,
            date: DateTime(2026, 12, 3),
            category: Category.food,
            method: PaymentMethod.cash,
            currency: 'JPY',
          ),
        ]),
        throwsA(isA<CurrencyConversionException>()),
      );
    });

    test('ConvertBudgetCurrencyUseCase converts categories/totals, skips same-currency, and resets flag on error',
        () async {
      final repo = FakeBudgetRepository(initialBudgets: {
        '2026-12': Budget(
          total: 1000,
          left: 800,
          categories: {'food': CategoryBudget(budget: 600, left: 400)},
          saving: 400,
          currency: 'MYR',
        ),
      });

      final failingUseCase = ConvertBudgetCurrencyUseCase(
        budgetRepository: repo,
        currencyConversionService: makeCurrencyService(fail: true),
      );
      await expectLater(
        failingUseCase.execute('2026-12', 'USD'),
        throwsA(isA<CurrencyConversionException>()),
      );

      final workingUseCase = ConvertBudgetCurrencyUseCase(
        budgetRepository: repo,
        currencyConversionService: makeCurrencyService(),
      );

      // Same-currency no-op does not rewrite repository
      final callsBefore = repo.setBudgetCalls.length;
      final same = await workingUseCase.execute('2026-12', 'MYR');
      expect(same!.currency, 'MYR');
      expect(repo.setBudgetCalls.length, callsBefore);

      // Full conversion MYR -> USD (x 0.25)
      final converted = await workingUseCase.execute('2026-12', 'USD');
      expect(converted!.currency, 'USD');
      expect(converted.total, 250.0);
      expect(converted.left, 200.0);
      expect(converted.saving, 100.0);
      expect(converted.categories['food']!.budget, 150.0);
      expect(converted.categories['food']!.left, 100.0);
    });

    test('RefreshBudgetUseCase filters strictly by monthId and skips setBudget when unchanged',
        () async {
      final budgetRepo = FakeBudgetRepository(initialBudgets: {
        '2026-12': Budget(
          total: 1000,
          left: 950,
          categories: {'food': CategoryBudget(budget: 500, left: 450)},
          saving: 500,
          currency: 'MYR',
        ),
      });
      final expensesRepo = FakeExpensesRepository([
        Expense(
          id: 'dec',
          remark: 'Dec meal',
          amount: 50,
          date: DateTime(2026, 12, 10),
          category: Category.food,
          method: PaymentMethod.cash,
        ),
        Expense(
          id: 'nov',
          remark: 'Nov meal',
          amount: 300,
          date: DateTime(2026, 11, 20),
          category: Category.food,
          method: PaymentMethod.cash,
        ),
      ]);
      final useCase = RefreshBudgetUseCase(
        budgetRepository: budgetRepo,
        expensesRepository: expensesRepo,
        budgetCalculationService:
            BudgetCalculationService(currencyService: makeCurrencyService()),
      );

      // Already matches Dec expense (50) -> skips setBudget
      await useCase.execute('2026-12');
      expect(budgetRepo.setBudgetCalls, isEmpty);

      // Add another Dec expense -> recalculates and saves
      await expensesRepo.addExpense(Expense(
        id: 'dec2',
        remark: 'Dinner',
        amount: 100,
        date: DateTime(2026, 12, 12),
        category: Category.food,
        method: PaymentMethod.card,
      ));
      final updated = await useCase.execute('2026-12');
      expect(updated!.left, 850.0); // Nov's 300 was ignored
      expect(updated.categories['food']!.left, 350.0);
      expect(budgetRepo.setBudgetCalls, ['2026-12']);
    });
  });
}
