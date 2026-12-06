import 'package:uuid/uuid.dart';

import '../../../data/local/database/app_database.dart' show AppDatabase;
import '../../entities/budget.dart';
import '../../entities/category.dart' as category;
import '../../entities/expense.dart';
import '../../repositories/budget_repository.dart';
import '../../repositories/expenses_repository.dart';
import '../../repositories/goals_repository.dart';
import '../../services/goal_funding_service.dart';

/// Funds goals from previous months' MYR savings in one database transaction.
class AllocateSavingsToGoalsUseCase {
  AllocateSavingsToGoalsUseCase({
    required GoalsRepository goalsRepository,
    required BudgetRepository budgetRepository,
    required ExpensesRepository expensesRepository,
    required GoalFundingService fundingService,
    required AppDatabase database,
  })  : _goalsRepository = goalsRepository,
        _budgetRepository = budgetRepository,
        _expensesRepository = expensesRepository,
        _fundingService = fundingService,
        _database = database;

  final GoalsRepository _goalsRepository;
  final BudgetRepository _budgetRepository;
  final ExpensesRepository _expensesRepository;
  final GoalFundingService _fundingService;
  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Future<Map<String, double>> execute() => _allocate();

  Future<Map<String, double>> executeCustom(double amount) =>
      _allocate(customAmount: amount);

  Future<Map<String, double>> _allocate({double? customAmount}) async {
    return _database.transaction(() async {
      final goals = await _goalsRepository.getActiveGoals();
      if (goals.isEmpty) return <String, double>{};

      final budgets =
          await _budgetRepository.getPreviousMonthBudgetsWithSavings();
      if (budgets.any((entry) => entry.budget.currency != 'MYR')) {
        throw StateError('Goal funding currently supports MYR budgets only');
      }
      final savingsCents = budgets.fold<int>(
        0,
        (sum, entry) => sum + _toCents(entry.budget.saving),
      );
      final available = savingsCents / 100;
      if (customAmount != null &&
          (!customAmount.isFinite ||
              customAmount <= 0 ||
              _toCents(customAmount) > savingsCents)) {
        throw StateError(
            'Funding amount must be positive and within available savings');
      }
      if (available <= 0) return <String, double>{};

      final requested =
          customAmount == null ? available : _toCents(customAmount) / 100;
      final rawDistribution = _fundingService.calculateFundingDistribution(
        activeGoals: goals,
        availableSavings: requested,
      );
      final distribution = _roundedDistribution(rawDistribution, requested);
      final totalCents = distribution.values.fold<int>(
        0,
        (sum, amount) => sum + _toCents(amount),
      );
      if (totalCents == 0) return <String, double>{};
      if (budgets.isEmpty || savingsCents < totalCents) {
        throw StateError('Insufficient saved budget for goal funding');
      }

      final goalsById = {for (final goal in goals) goal.id: goal};
      for (final entry in distribution.entries) {
        final goal = goalsById[entry.key];
        if (goal == null) {
          throw StateError('Funding plan contains an unknown goal');
        }
        await _goalsRepository.updateGoal(
          goal.copyWithNewAmount(goal.currentAmount + entry.value),
        );
      }

      var remainingCents = totalCents;
      for (final entry in budgets) {
        if (remainingCents == 0) break;
        final savedCents = _toCents(entry.budget.saving);
        final spentCents =
            savedCents < remainingCents ? savedCents : remainingCents;
        if (spentCents <= 0) continue;
        final spent = spentCents / 100;
        final others = entry.budget.categories[category.Category.others.id];
        final updatedCategories =
            Map<String, CategoryBudget>.from(entry.budget.categories)
              ..[category.Category.others.id] = CategoryBudget(
                budget: (others?.budget ?? 0) + spent,
                left: others?.left ?? 0,
              );
        final newSavingCents = savedCents - spentCents;
        final newLeftCents = _toCents(entry.budget.left) - spentCents;
        await _budgetRepository.setBudget(
          entry.monthId,
          entry.budget.copyWith(
            categories: updatedCategories,
            saving: newSavingCents <= 0 ? 0.0 : newSavingCents / 100,
            left: newLeftCents / 100,
          ),
        );
        await _expensesRepository.addExpense(Expense(
          id: _uuid.v4(),
          remark: 'Goals funding',
          amount: spent,
          date: _lastDayOfMonth(entry.monthId),
          category: category.Category.others,
          method: PaymentMethod.other,
          description: 'Savings allocated to financial goals',
          currency: 'MYR',
        ));
        remainingCents -= spentCents;
      }
      if (remainingCents != 0) {
        throw StateError('Unable to apply the full goal funding amount');
      }
      return distribution;
    });
  }

  Map<String, double> _roundedDistribution(
      Map<String, double> raw, double requested) {
    var remainingCents = _toCents(requested);
    final result = <String, double>{};
    for (final entry in raw.entries) {
      if (!entry.value.isFinite || entry.value < 0) {
        throw StateError('Invalid goal funding amount');
      }
      final cents = _toCents(entry.value);
      final accepted = cents < remainingCents ? cents : remainingCents;
      if (accepted > 0) result[entry.key] = accepted / 100;
      remainingCents -= accepted;
    }
    return result;
  }

  int _toCents(double amount) => (amount * 100).round();

  DateTime _lastDayOfMonth(String monthId) {
    final parts = monthId.split('-');
    if (parts.length != 2) throw FormatException('Invalid month: $monthId');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]) + 1, 0);
  }

  Future<double> getAvailableSavings() async {
    final budgets =
        await _budgetRepository.getPreviousMonthBudgetsWithSavings();
    if (budgets.any((entry) => entry.budget.currency != 'MYR')) {
      throw StateError('Goal funding currently supports MYR budgets only');
    }
    return budgets.fold<double>(
      0,
      (sum, entry) => sum + entry.budget.saving,
    );
  }

  Future<Map<String, double>> previewDistribution() async {
    final goals = await _goalsRepository.getActiveGoals();
    final available = await getAvailableSavings();
    if (goals.isEmpty || available <= 0) return {};
    final distribution = _fundingService.calculateFundingDistribution(
      activeGoals: goals,
      availableSavings: available,
    );
    return _roundedDistribution(distribution, available);
  }

  Future<Map<String, double>> previewCustomDistribution(double amount) async {
    final available = await getAvailableSavings();
    if (!amount.isFinite ||
        amount <= 0 ||
        _toCents(amount) > _toCents(available)) {
      throw StateError(
          'Funding amount must be positive and within available savings');
    }
    final goals = await _goalsRepository.getActiveGoals();
    if (goals.isEmpty) return {};
    final normalizedAmount = _toCents(amount) / 100;
    final distribution = _fundingService.calculateFundingDistribution(
      activeGoals: goals,
      availableSavings: normalizedAmount,
    );
    return _roundedDistribution(distribution, normalizedAmount);
  }
}
