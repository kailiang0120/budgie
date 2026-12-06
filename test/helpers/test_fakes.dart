import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budgie/data/infrastructure/network/connectivity_service.dart';
import 'package:budgie/data/infrastructure/services/notification_listener_service.dart';
import 'package:budgie/data/infrastructure/services/notification_service.dart';
import 'package:budgie/data/infrastructure/services/permission_handler_service.dart';
import 'package:budgie/data/infrastructure/services/settings_service.dart';
import 'package:budgie/data/infrastructure/storage/settings_storage.dart';
import 'package:budgie/data/local/database/app_database.dart' show AppDatabase;
import 'package:budgie/data/models/expense_detection_models.dart';
import 'package:budgie/data/models/spending_behavior_models.dart';
import 'package:budgie/domain/entities/budget.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/entities/financial_goal.dart';
import 'package:budgie/domain/entities/user_behavior_profile.dart';
import 'package:budgie/domain/repositories/analysis_repository.dart';
import 'package:budgie/domain/repositories/budget_repository.dart';
import 'package:budgie/domain/repositories/expenses_repository.dart';
import 'package:budgie/domain/repositories/goals_repository.dart';
import 'package:budgie/domain/repositories/user_behavior_repository.dart';

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({bool initialConnected = true})
      : _connected = initialConnected;

  bool _connected;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  void setConnected(bool value) {
    _connected = value;
    _controller.add(value);
  }

  @override
  Stream<bool> get connectionStatusStream => _controller.stream;

  @override
  Future<bool> get isConnected async => _connected;

  Future<void> dispose() => _controller.close();
}

class FakeBudgetRepository implements BudgetRepository {
  FakeBudgetRepository({Map<String, Budget>? initialBudgets})
      : budgets = Map<String, Budget>.from(initialBudgets ?? {});

  final Map<String, Budget> budgets;
  final List<String> setBudgetCalls = [];
  DateTime Function()? nowProvider;

  @override
  Future<Budget?> getBudget(String monthId) async => budgets[monthId];

  @override
  Future<void> setBudget(String monthId, Budget budget) async {
    setBudgetCalls.add(monthId);
    budgets[monthId] = budget;
  }

  @override
  Future<void> deleteBudget(String monthId) async {
    budgets.remove(monthId);
  }

  @override
  Future<List<BudgetWithMonth>> getBudgetsWithSavings(
      List<String> monthIds) async {
    return monthIds
        .where((id) => budgets.containsKey(id))
        .map((id) => BudgetWithMonth(monthId: id, budget: budgets[id]!))
        .toList();
  }

  @override
  Future<List<BudgetWithMonth>> getBudgetsWithAvailableSavings() async {
    final entries = budgets.entries
        .where((e) => e.value.left > 0)
        .map((e) => BudgetWithMonth(monthId: e.key, budget: e.value))
        .toList()
      ..sort((a, b) => a.monthId.compareTo(b.monthId));
    return entries;
  }

  @override
  Future<List<BudgetWithMonth>> getPreviousMonthBudgetsWithSavings() async {
    final now = nowProvider?.call() ?? DateTime.now();
    final currentMonthId =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final entries = budgets.entries
        .where((e) => e.key.compareTo(currentMonthId) < 0 && e.value.saving > 0)
        .map((e) => BudgetWithMonth(monthId: e.key, budget: e.value))
        .toList()
      ..sort((a, b) => a.monthId.compareTo(b.monthId));
    return entries;
  }
}

class FakeExpensesRepository implements ExpensesRepository {
  FakeExpensesRepository([List<Expense>? initial])
      : expenses = List<Expense>.from(initial ?? []);

  final List<Expense> expenses;

  @override
  Future<List<Expense>> getExpenses() async => List<Expense>.from(expenses);

  @override
  Future<void> addExpense(Expense expense) async {
    expenses.add(expense);
  }

  @override
  Future<void> updateExpense(Expense expense) async {
    final index = expenses.indexWhere((e) => e.id == expense.id);
    if (index != -1) {
      expenses[index] = expense;
    }
  }

  @override
  Future<void> deleteExpense(String id) async {
    expenses.removeWhere((e) => e.id == id);
  }
}

class FakeGoalsRepository implements GoalsRepository {
  FakeGoalsRepository({
    List<FinancialGoal>? initialGoals,
    List<GoalHistory>? initialHistory,
  })  : goals = List<FinancialGoal>.from(initialGoals ?? []),
        history = List<GoalHistory>.from(initialHistory ?? []);

  final List<FinancialGoal> goals;
  final List<GoalHistory> history;

  @override
  Future<List<FinancialGoal>> getActiveGoals() async =>
      goals.where((g) => !g.isCompleted).toList();

  @override
  Future<FinancialGoal?> getGoalById(String id) async {
    for (final g in goals) {
      if (g.id == id) return g;
    }
    return null;
  }

  @override
  Future<bool> saveGoal(FinancialGoal goal) async {
    if (goals.where((g) => !g.isCompleted).length >= 3) return false;
    goals.add(goal);
    return true;
  }

  @override
  Future<void> updateGoal(FinancialGoal goal) async {
    final index = goals.indexWhere((g) => g.id == goal.id);
    if (index != -1) {
      goals[index] = goal;
    }
  }

  @override
  Future<void> deleteGoal(String id) async {
    goals.removeWhere((g) => g.id == id);
  }

  @override
  Future<void> completeGoal(String id, {String? notes}) async {
    final index = goals.indexWhere((g) => g.id == id);
    if (index != -1) {
      final goal = goals[index];
      goals[index] = goal.markAsCompleted();
      history.add(GoalHistory(
        id: 'hist_${goal.id}',
        goalId: goal.id,
        title: goal.title,
        targetAmount: goal.targetAmount,
        finalAmount: goal.currentAmount,
        createdDate: goal.createdAt,
        completedDate: DateTime.now(),
        icon: goal.icon,
        notes: notes,
      ));
    }
  }

  @override
  Future<List<GoalHistory>> getGoalHistory() async =>
      List<GoalHistory>.from(history);

  @override
  Future<int> countActiveGoals() async =>
      goals.where((g) => !g.isCompleted).length;

  @override
  Future<bool> canAddMoreGoals() async => (await countActiveGoals()) < 3;
}

class FakeUserBehaviorRepository implements UserBehaviorRepository {
  FakeUserBehaviorRepository({Map<String, UserBehaviorProfile>? initial})
      : profiles = Map<String, UserBehaviorProfile>.from(initial ?? {});

  final Map<String, UserBehaviorProfile> profiles;

  @override
  Future<UserBehaviorProfile?> getUserBehaviorProfile(String userId) async =>
      profiles[userId];

  @override
  Future<void> saveUserBehaviorProfile(UserBehaviorProfile profile) async {
    profiles[profile.userId] = profile;
  }

  @override
  Future<void> deleteUserBehaviorProfile(String userId) async {
    profiles.remove(userId);
  }

  @override
  Future<bool> hasCompleteBehaviorProfile(String userId) async =>
      profiles[userId]?.isComplete ?? false;

  @override
  Future<List<UserBehaviorProfile>> getAllUserBehaviorProfiles() async =>
      profiles.values.toList();

  @override
  Future<void> updateBehaviorProfileFields(
    String userId,
    Map<String, dynamic> updates,
  ) async {}

  @override
  Future<void> cleanupDuplicateProfiles(String userId) async {}
}

class FakeAnalysisRepository implements AnalysisRepository {
  final Map<String, SpendingBehaviorAnalysisResult> store = {};

  @override
  Future<void> saveAnalysis(
    String userId,
    SpendingBehaviorAnalysisResult analysis,
  ) async {
    store[userId] = analysis;
  }

  @override
  Future<SpendingBehaviorAnalysisResult?> getLatestAnalysis(
      String userId) async =>
      store[userId];
}

class FakeSettingsStorage extends SettingsStorage {
  FakeSettingsStorage({
    String initialTheme = 'light',
    bool initialAllowNotification = false,
    bool initialAutoBudget = false,
    String initialCurrency = 'MYR',
    bool initialBiometric = false,
  }) : _data = {
          'theme': initialTheme,
          'allowNotification': initialAllowNotification,
          'autoBudget': initialAutoBudget,
          'currency': initialCurrency,
          'biometricEnabled': initialBiometric,
        };

  final Map<String, dynamic> _data;
  bool throwOnSave = false;

  @override
  Future<Map<String, dynamic>> loadAll() async =>
      Map<String, dynamic>.from(_data);

  @override
  Future<void> saveTheme(String theme) async {
    if (throwOnSave) throw Exception('Simulated storage failure');
    _data['theme'] = theme;
  }

  @override
  Future<void> saveNotificationEnabled(bool enabled) async {
    if (throwOnSave) throw Exception('Simulated storage failure');
    _data['allowNotification'] = enabled;
  }

  @override
  Future<void> saveAutoBudget(bool enabled) async {
    if (throwOnSave) throw Exception('Simulated storage failure');
    _data['autoBudget'] = enabled;
  }

  @override
  Future<void> saveCurrency(String currency) async {
    if (throwOnSave) throw Exception('Simulated storage failure');
    _data['currency'] = currency;
  }

  @override
  Future<void> saveBiometricEnabled(bool enabled) async {
    if (throwOnSave) throw Exception('Simulated storage failure');
    _data['biometricEnabled'] = enabled;
  }

  @override
  Future<void> clearAll() async {
    _data['theme'] = 'light';
    _data['allowNotification'] = false;
    _data['autoBudget'] = false;
    _data['currency'] = 'MYR';
    _data['biometricEnabled'] = false;
  }
}

class FakePermissionHandlerService extends Fake
    implements PermissionHandlerService {
  bool basicNotificationGranted;
  bool listenerPermissionGranted;
  bool requestGranted;
  bool batteryOptimizationsIgnored;
  final List<PermissionFeature> requestedFeatures = [];

  FakePermissionHandlerService({
    this.basicNotificationGranted = true,
    this.listenerPermissionGranted = true,
    this.requestGranted = true,
    this.batteryOptimizationsIgnored = true,
  });

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasNotificationPermission() async => basicNotificationGranted;

  @override
  Future<bool> hasNotificationListenerPermission() async =>
      listenerPermissionGranted;

  @override
  Future<bool> hasIgnoreBatteryOptimizationsPermission() async =>
      batteryOptimizationsIgnored;

  @override
  Future<bool> requestIgnoreBatteryOptimizationsPermission() async =>
      batteryOptimizationsIgnored;

  @override
  Future<bool> hasPermissionsForFeature(PermissionFeature feature) async {
    if (feature == PermissionFeature.notifications) {
      return basicNotificationGranted && listenerPermissionGranted;
    }
    return requestGranted;
  }

  @override
  Future<PermissionStatus> requestPermissionsForFeature(
      PermissionFeature feature, BuildContext? context) async {
    requestedFeatures.add(feature);
    return PermissionStatus(
      isGranted: requestGranted,
      feature: feature,
      message: requestGranted ? 'Granted' : 'Denied',
    );
  }
}

class FakeNotificationListenerService extends Fake
    implements NotificationListenerService {
  bool started = false;
  bool stopped = false;
  bool _listening = false;

  @override
  bool get isListening => _listening;

  @override
  Future<void> initialize({SettingsService? settingsService}) async {}

  @override
  void setNotificationCallback(
      Function(String title, String content, String packageName,
              DateTime timestamp, String eventId)
          callback) {}

  @override
  Future<bool> startListening() async {
    started = true;
    _listening = true;
    return true;
  }

  @override
  Future<void> stopListening() async {
    stopped = true;
    _listening = false;
  }

  @override
  void dispose() {}
}

class FakeNotificationService extends Fake implements NotificationService {
  final List<({String detectionId, ExpenseExtractionResult result})> sent = [];

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> sendExpenseDetectedNotification({
    required String detectionId,
    required ExpenseExtractionResult extractionResult,
    required DateTime timestamp,
  }) async {
    sent.add((detectionId: detectionId, result: extractionResult));
    return true;
  }
}

class FakeAppDatabase extends Fake implements AppDatabase {
  @override
  Future<T> transaction<T>(
    Future<T> Function() action, {
    bool requireNew = false,
  }) {
    return action();
  }
}
