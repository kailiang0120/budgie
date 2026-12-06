import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budgie/domain/entities/budget.dart';
import 'package:budgie/domain/entities/financial_goal.dart';
import 'package:budgie/domain/services/goal_funding_service.dart';
import 'package:budgie/domain/usecase/goals/allocate_savings_to_goals_usecase.dart';
import '../helpers/test_fakes.dart';

void main() {
  GoalIcon icon() => GoalIcon(
        icon: Icons.savings,
        name: 'savings',
        color: Colors.blue,
      );

  group('GoalFundingService & AllocateSavingsToGoalsUseCase', () {
    test('GoalFundingService handles completed, zero-target, overfunded, and capped goals without NaN',
        () {
      final service = GoalFundingService();
      final futureDeadline = DateTime.now().add(const Duration(days: 60));

      final goals = [
        FinancialGoal(
          id: 'completed',
          title: 'Done',
          targetAmount: 500,
          currentAmount: 500,
          deadline: futureDeadline,
          icon: icon(),
          isCompleted: true,
        ),
        FinancialGoal(
          id: 'zero',
          title: 'Zero Target',
          targetAmount: 0,
          currentAmount: 0,
          deadline: futureDeadline,
          icon: icon(),
        ),
        FinancialGoal(
          id: 'overfunded',
          title: 'Over',
          targetAmount: 100,
          currentAmount: 150,
          deadline: futureDeadline,
          icon: icon(),
        ),
        FinancialGoal(
          id: 'small',
          title: 'Small Remaining',
          targetAmount: 200,
          currentAmount: 180,
          deadline: futureDeadline,
          icon: icon(),
        ),
      ];

      final dist = service.calculateFundingDistribution(
        activeGoals: goals,
        availableSavings: 500,
      );

      expect(dist.containsKey('completed'), isFalse);
      expect(dist.containsKey('zero'), isFalse);
      expect(dist.containsKey('overfunded'), isFalse);
      expect(dist['small'], 20.0);
      expect(dist.values.every((v) => v.isFinite && v >= 0), isTrue);

      // Zero totalUrgencyScore / boundary: far future (clamped 1.0 time) but zero target filtered;
      // verify all-filtered yields empty map cleanly
      expect(
        service.calculateFundingDistribution(
          activeGoals: [goals[0], goals[1], goals[2]],
          availableSavings: 100,
        ),
        isEmpty,
      );
    });

    test(
        'allocates multi-month MYR savings cleanly with cent precision, goal updates, budget updates, and expenses',
        () async {
      final budgetRepo = FakeBudgetRepository(initialBudgets: {
        '2025-02': Budget(
          total: 1000,
          left: 250.30,
          categories: {
            'food': CategoryBudget(budget: 500, left: 250.30),
            'others': CategoryBudget(budget: 300, left: 0),
          },
          saving: 200.00,
          currency: 'MYR',
        ),
        '2025-03': Budget(
          total: 1000,
          left: 150.10,
          categories: {
            'food': CategoryBudget(budget: 850, left: 0),
          },
          saving: 150.10,
          currency: 'MYR',
        ),
        // Current/future month should be excluded
        '2026-12': Budget(
          total: 2000,
          left: 500,
          categories: {'food': CategoryBudget(budget: 1500, left: 500)},
          saving: 500,
          currency: 'MYR',
        ),
      })
        ..nowProvider = () => DateTime(2026, 12, 6);

      final goal1 = FinancialGoal(
        id: 'g1',
        title: 'Emergency',
        targetAmount: 1000,
        currentAmount: 100,
        deadline: DateTime.now().add(const Duration(days: 30)),
        icon: icon(),
      );
      final goal2 = FinancialGoal(
        id: 'g2',
        title: 'Trip',
        targetAmount: 1000,
        currentAmount: 500,
        deadline: DateTime.now().add(const Duration(days: 180)),
        icon: icon(),
      );

      final goalsRepo = FakeGoalsRepository(initialGoals: [goal1, goal2]);
      final expensesRepo = FakeExpensesRepository();
      final useCase = AllocateSavingsToGoalsUseCase(
        goalsRepository: goalRepoOrNull(goalsRepo),
        budgetRepository: budgetRepo,
        expensesRepository: expensesRepo,
        fundingService: GoalFundingService(),
        database: FakeAppDatabase(),
      );

      final preview = await useCase.previewDistribution();
      final result = await useCase.execute();
      expect(result, preview);

      // Total distributed <= 350.10
      final totalDistributed =
          result.values.fold<double>(0, (sum, v) => sum + v);
      expect(totalDistributed, closeTo(350.10, 0.02));

      // Goals updated
      final updatedG1 = await goalsRepo.getGoalById('g1');
      final updatedG2 = await goalsRepo.getGoalById('g2');
      expect(updatedG1!.currentAmount, closeTo(100 + (result['g1'] ?? 0), 0.001));
      expect(updatedG2!.currentAmount, closeTo(500 + (result['g2'] ?? 0), 0.001));

      // Previous budgets depleted accurately (2025-02 had 200.00, 2025-03 had 150.10)
      final febBudget = await budgetRepo.getBudget('2025-02');
      final marBudget = await budgetRepo.getBudget('2025-03');
      expect(febBudget!.saving, 0.0);
      expect(febBudget.left, closeTo(50.30, 0.001));
      expect(febBudget.categories['others']!.budget, closeTo(500.0, 0.001));
      expect(marBudget!.saving, closeTo(0.0, 0.02));

      // Expenses created on last day of each contributing month
      expect(expensesRepo.expenses.length, 2);
      expect(expensesRepo.expenses[0].remark, 'Goals funding');
      expect(expensesRepo.expenses[0].date, DateTime(2025, 2, 28));
      expect(expensesRepo.expenses[1].date, DateTime(2025, 3, 31));
    });

    test('previewCustomDistribution matches executeCustom and rejects invalid amounts or non-MYR budgets',
        () async {
      final budgetRepo = FakeBudgetRepository(initialBudgets: {
        '2025-01': Budget(
          total: 1000,
          left: 100,
          categories: {'food': CategoryBudget(budget: 900, left: 0)},
          saving: 100,
          currency: 'USD',
        ),
      })
        ..nowProvider = () => DateTime(2026, 12, 6);

      final goalsRepo = FakeGoalsRepository(initialGoals: [
        FinancialGoal(
          id: 'g1',
          title: 'Laptop',
          targetAmount: 1000,
          currentAmount: 0,
          deadline: DateTime.now().add(const Duration(days: 60)),
          icon: icon(),
        ),
      ]);
      final expensesRepo = FakeExpensesRepository();
      final useCase = AllocateSavingsToGoalsUseCase(
        goalsRepository: goalsRepo,
        budgetRepository: budgetRepo,
        expensesRepository: expensesRepo,
        fundingService: GoalFundingService(),
        database: FakeAppDatabase(),
      );

      // Non-MYR rejected
      await expectLater(useCase.execute(), throwsStateError);

      // Switch to MYR
      await budgetRepo.setBudget(
        '2025-01',
        Budget(
          total: 1000,
          left: 100,
          categories: {'food': CategoryBudget(budget: 900, left: 0)},
          saving: 100,
          currency: 'MYR',
        ),
      );

      // Negative, zero, and exceeding available savings rejected
      await expectLater(useCase.executeCustom(0), throwsStateError);
      await expectLater(useCase.executeCustom(-5), throwsStateError);
      await expectLater(useCase.executeCustom(150), throwsStateError);
      await expectLater(useCase.previewCustomDistribution(150), throwsStateError);

      final previewCustom = await useCase.previewCustomDistribution(60);
      final execCustom = await useCase.executeCustom(60);
      expect(execCustom, previewCustom);
      expect(execCustom['g1'], 60.0);
      expect((await budgetRepo.getBudget('2025-01'))!.saving, 40.0);
    });
  });
}

FakeGoalsRepository goalRepoOrNull(FakeGoalsRepository repo) => repo;
