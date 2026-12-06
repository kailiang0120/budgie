import 'package:workmanager/workmanager.dart';
import 'package:flutter/foundation.dart';

import '../../../di/injection_container.dart' as di;
import 'settings_service.dart';
import '../../../domain/services/budget_reallocation_service.dart';
import '../../../domain/repositories/user_behavior_repository.dart';
import '../../../domain/usecase/expense/process_recurring_expenses_usecase.dart';

const autoReallocationTask = 'autoReallocationTask';
const recurringExpenseTask = 'recurringExpenseTask';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Initialize the app container for local background tasks.
      await di.init();

      final settingsService = di.sl<SettingsService>();
      await settingsService.loadPersistedSettings();

      // For auto budget task
      if (task == autoReallocationTask && !settingsService.autoBudget) {
        if (kDebugMode) {
          debugPrint(
              'Background task skipped: User has disabled automatic budget features.');
        }
        return Future.value(true);
      }

      if (kDebugMode) {
        debugPrint('Background task started: $task');
      }

      switch (task) {
        case autoReallocationTask:
          // Execute auto budget reallocation
          try {
            final reallocationService = di.sl<BudgetReallocationService>();
            final userBehaviorRepository = di.sl<UserBehaviorRepository>();
            final allUsers =
                await userBehaviorRepository.getAllUserBehaviorProfiles();
            final now = DateTime.now();
            final monthId =
                '${now.year}-${now.month.toString().padLeft(2, '0')}';
            for (final user in allUsers) {
              if (kDebugMode) {
                debugPrint(
                    '🔄 Background: Starting auto budget reallocation for ${user.userId} in $monthId');
              }
              await reallocationService.reallocateBudget(user.userId, monthId);
              if (kDebugMode) {
                debugPrint(
                    '✅ Background: Auto budget reallocation for ${user.userId} completed successfully');
              }
            }
          } catch (e) {
            if (kDebugMode) {
              debugPrint('❌ Background: Auto budget reallocation failed: $e');
            }
          }
          break;
        case recurringExpenseTask:
          // Execute recurring expense processing
          await di.sl<ProcessRecurringExpensesUseCase>().execute();
          if (kDebugMode) {
            debugPrint('Background recurring expense processing completed.');
          }
          break;
      }
      return Future.value(true);
    } catch (err) {
      if (kDebugMode) {
        debugPrint('Error in background task: $err');
      }
      return Future.value(false);
    }
  });
}

class BackgroundTaskService {
  Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: kDebugMode,
    );
    // Remove the old placeholder sync job from existing installations.
    await Workmanager().cancelByUniqueName('2');
  }

  Future<void> scheduleAutoReallocationTask() async {
    await Workmanager().registerPeriodicTask(
      '1',
      autoReallocationTask,
      frequency: const Duration(hours: 24),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
    debugPrint('Auto budget reallocation task scheduled.');
  }

  Future<void> cancelAutoReallocationTask() async {
    await Workmanager().cancelByUniqueName('1');
    debugPrint('Auto budget reallocation task canceled.');
  }

  Future<void> scheduleRecurringExpenseTask() async {
    await Workmanager().registerPeriodicTask(
      '3',
      recurringExpenseTask,
      frequency: const Duration(hours: 1),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
    debugPrint('Recurring expense processing task scheduled.');
  }

  Future<void> cancelRecurringExpenseTask() async {
    await Workmanager().cancelByUniqueName('3');
    debugPrint('Recurring expense processing task canceled.');
  }
}
