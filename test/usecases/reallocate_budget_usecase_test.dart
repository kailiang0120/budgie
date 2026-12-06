import 'package:flutter_test/flutter_test.dart';

import 'package:budgie/data/models/budget_reallocation_models.dart';
import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/domain/entities/budget.dart';
import 'package:budgie/domain/entities/category.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/services/budget_calculation_service.dart';
import 'package:budgie/domain/usecase/budget/reallocate_budget_usecase.dart';
import '../helpers/test_fakes.dart';

void main() {
  group('ReallocateBudgetUseCase', () {
    late FakeBudgetRepository budgetRepo;
    late FakeExpensesRepository expensesRepo;
    late ReallocateBudgetUseCase useCase;

    setUp(() {
      budgetRepo = FakeBudgetRepository(initialBudgets: {
        '2026-12': Budget(
          total: 1000,
          left: 700,
          categories: {
            'entertainment': CategoryBudget(budget: 300, left: 250),
            'food': CategoryBudget(budget: 500, left: 250),
          },
          saving: 200,
          currency: 'MYR',
        ),
      });
      expensesRepo = FakeExpensesRepository([
        Expense(
          id: 'e1',
          remark: 'Movie',
          amount: 50,
          date: DateTime(2026, 12, 5),
          category: Category.entertainment,
          method: PaymentMethod.card,
        ),
        Expense(
          id: 'e2',
          remark: 'Lunch',
          amount: 250,
          date: DateTime(2026, 12, 6),
          category: Category.food,
          method: PaymentMethod.cash,
        ),
      ]);
      useCase = ReallocateBudgetUseCase(
        budgetRepository: budgetRepo,
        expensesRepository: expensesRepo,
        budgetCalculationService: BudgetCalculationService(
          currencyService: CurrencyConversionService(),
        ),
      );
    });

    test('applies only High priority suggestions and ignores Medium/Low',
        () async {
      final updated = await useCase.execute('2026-12', [
        ReallocationSuggestion(
          fromCategory: 'Entertainment',
          toCategory: 'Food',
          amount: 100,
          criticality: 'High',
          reason: 'Food overspending',
        ),
        ReallocationSuggestion(
          fromCategory: 'Entertainment',
          toCategory: 'Food',
          amount: 50,
          criticality: 'Medium',
          reason: 'Should be ignored',
        ),
        ReallocationSuggestion(
          fromCategory: 'Food',
          toCategory: 'Saving',
          amount: 25,
          criticality: 'low',
          reason: 'Should be ignored',
        ),
      ]);

      expect(updated.categories['entertainment']!.budget, 200);
      expect(updated.categories['entertainment']!.left, 150); // 200 - 50 spent
      expect(updated.categories['food']!.budget, 600);
      expect(updated.categories['food']!.left, 350); // 600 - 250 spent
      expect(updated.saving, 200);
      expect(updated.left, 700); // 1000 - (50 + 250)
    });

    test('supports Category -> Saving and Saving -> Category with case-insensitive matching',
        () async {
      final updated = await useCase.execute('2026-12', [
        ReallocationSuggestion(
          fromCategory: 'entertainment',
          toCategory: 'SAVINGS',
          amount: 80,
          criticality: 'HIGH',
          reason: 'Save unused entertainment',
        ),
        ReallocationSuggestion(
          fromCategory: 'Saving',
          toCategory: 'FOOD',
          amount: 50,
          criticality: 'high',
          reason: 'Boost food budget',
        ),
      ]);

      expect(updated.categories['entertainment']!.budget, 220);
      expect(updated.categories['food']!.budget, 550);
      expect(updated.saving, 230); // 200 + 80 - 50
    });

    test('skips insufficient source funds and throws on invalid amount or same source/target',
        () async {
      // Insufficient funds -> skipped cleanly without error
      final skipped = await useCase.execute('2026-12', [
        ReallocationSuggestion(
          fromCategory: 'entertainment',
          toCategory: 'food',
          amount: 500, // left is 250
          criticality: 'High',
          reason: 'Too large',
        ),
      ]);
      expect(skipped.categories['entertainment']!.budget, 300);

      // Negative/zero amount throws ReallocationException
      await expectLater(
        useCase.execute('2026-12', [
          ReallocationSuggestion(
            fromCategory: 'entertainment',
            toCategory: 'food',
            amount: 0,
            criticality: 'High',
            reason: 'Invalid',
          ),
        ]),
        throwsA(isA<ReallocationException>()),
      );

      // Same source and target throws ReallocationException
      await expectLater(
        useCase.execute('2026-12', [
          ReallocationSuggestion(
            fromCategory: 'Food',
            toCategory: 'food',
            amount: 10,
            criticality: 'High',
            reason: 'No-op',
          ),
        ]),
        throwsA(isA<ReallocationException>()),
      );
    });
  });
}
