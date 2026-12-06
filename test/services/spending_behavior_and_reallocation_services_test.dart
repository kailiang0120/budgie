import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:budgie/data/infrastructure/services/budgie_api_client.dart';
import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/data/infrastructure/services/settings_service.dart';
import 'package:budgie/data/models/exceptions.dart';
import 'package:budgie/domain/entities/budget.dart';
import 'package:budgie/domain/entities/category.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/entities/user_behavior_profile.dart';
import 'package:budgie/domain/services/budget_calculation_service.dart';
import 'package:budgie/domain/services/budget_reallocation_service.dart';
import 'package:budgie/domain/services/spending_behavior_analysis_service.dart';
import 'package:budgie/domain/usecase/budget/reallocate_budget_usecase.dart'
    show ReallocateBudgetUseCase;
import '../helpers/test_fakes.dart';

void main() {
  UserBehaviorProfile makeProfile({bool isComplete = true}) {
    final now = DateTime(2026, 12, 1);
    return UserBehaviorProfile(
      id: 'p1',
      userId: 'guest_user',
      incomeStability: IncomeStability.stable,
      spendingMentality: SpendingMentality.balanced,
      riskAppetite: RiskAppetite.medium,
      financialLiteracyLevel: FinancialLiteracyLevel.intermediate,
      financialPriority: FinancialPriority.saving,
      savingHabit: SavingHabit.regular,
      financialStressLevel: FinancialStressLevel.low,
      occupation: Occupation.employed,
      createdAt: now,
      updatedAt: now,
      dataConsentAcceptedAt: now,
      isComplete: isComplete,
    );
  }

  List<Expense> makeExpenses(int count, {DateTime? baseDate}) {
    final start = baseDate ?? DateTime(2026, 12, 1);
    return List.generate(
      count,
      (i) => Expense(
        id: 'e$i',
        remark: 'Item $i',
        amount: 20,
        date: start.add(Duration(days: i % 10)),
        category: Category.food,
        method: PaymentMethod.card,
      ),
    );
  }

  Budget makeBudget({double total = 1000}) {
    return Budget(
      total: total,
      left: total - 200,
      categories: {
        'food': CategoryBudget(budget: total * 0.5, left: total * 0.5 - 200),
        'entertainment': CategoryBudget(budget: total * 0.3, left: total * 0.3),
      },
      saving: total * 0.2,
      currency: 'MYR',
    );
  }

  group('SpendingBehaviorAnalysisService', () {
    test('enforces connectivity, data, budget, profile, and >= 10 expenses in month window',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: false);
      late Map<String, dynamic> sentRequest;
      final apiClient = BudgieApiClient(
        client: MockClient((request) async {
          sentRequest = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'categoryInsights': [
                {
                  'categoryName': 'food',
                  'budgetAmount': 500,
                  'spentAmount': 200,
                  'utilizationRate': 40.0,
                  'status': 'under_budget',
                  'insight': 'Good control',
                }
              ],
              'keyInsights': ['Steady spending'],
              'actionableRecommendations': ['Keep saving'],
              'summary': 'On track',
              'metadata': {'model': 'gemini'},
            }),
            200,
          );
        }),
        connectivityService: connectivity,
      );

      final service = SpendingBehaviorAnalysisService(
        apiClient: apiClient,
        connectivityService: connectivity,
      );
      final asOfDate = DateTime(2026, 12, 15);

      // Offline
      await expectLater(
        service.analyzeSpendingBehavior(
          historicalExpenses: makeExpenses(10),
          currentBudget: makeBudget(),
          userProfile: makeProfile(),
          asOfDate: asOfDate,
        ),
        throwsA(isA<AIApiException>()
            .having((e) => e.code, 'code', 'NO_CONNECTIVITY')),
      );

      connectivity.setConnected(true);

      // Empty expenses
      await expectLater(
        service.analyzeSpendingBehavior(
          historicalExpenses: const [],
          currentBudget: makeBudget(),
          userProfile: makeProfile(),
          asOfDate: asOfDate,
        ),
        throwsA(isA<AIApiException>()
            .having((e) => e.code, 'code', 'INSUFFICIENT_DATA')),
      );

      // Budget total <= 0
      await expectLater(
        service.analyzeSpendingBehavior(
          historicalExpenses: makeExpenses(10),
          currentBudget: makeBudget(total: 0),
          userProfile: makeProfile(),
          asOfDate: asOfDate,
        ),
        throwsA(isA<AIApiException>()
            .having((e) => e.code, 'code', 'INVALID_BUDGET')),
      );

      // Incomplete profile
      await expectLater(
        service.analyzeSpendingBehavior(
          historicalExpenses: makeExpenses(10),
          currentBudget: makeBudget(),
          userProfile: makeProfile(isComplete: false),
          asOfDate: asOfDate,
        ),
        throwsA(isA<AIApiException>()
            .having((e) => e.code, 'code', 'INCOMPLETE_PROFILE')),
      );

      // Less than 10 expenses in window (e.g. 9 in Dec + 5 from Nov + 5 after asOfDate)
      final mixedExpenses = [
        ...makeExpenses(9, baseDate: DateTime(2026, 12, 1)),
        ...makeExpenses(5, baseDate: DateTime(2026, 11, 1)),
        ...makeExpenses(5, baseDate: DateTime(2026, 12, 20)),
      ];
      await expectLater(
        service.analyzeSpendingBehavior(
          historicalExpenses: mixedExpenses,
          currentBudget: makeBudget(),
          userProfile: makeProfile(),
          asOfDate: asOfDate,
        ),
        throwsA(isA<AIApiException>()
            .having((e) => e.code, 'code', 'INSUFFICIENT_RECENT_DATA')),
      );

      // Valid >= 10 expenses in month window; outside-window expenses stripped before API call
      final fullExpenses = [
        ...makeExpenses(10, baseDate: DateTime(2026, 12, 1)),
        ...makeExpenses(3, baseDate: DateTime(2026, 12, 20)),
      ];
      final result = await service.analyzeSpendingBehavior(
        historicalExpenses: fullExpenses,
        currentBudget: makeBudget(),
        userProfile: makeProfile(),
        asOfDate: asOfDate,
      );

      expect(result.summary, 'On track');
      expect((sentRequest['historicalExpenses'] as List).length, 10);
    });
  });

  group('BudgetReallocationService', () {
    test('handles autoBudget disabled, invalid monthId, missing budget/profile, empty suggestions, and High suggestions',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: true);
      var apiSuggestions = <Map<String, dynamic>>[];

      final apiClient = BudgieApiClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({'suggestions': apiSuggestions}),
              200,
            )),
        connectivityService: connectivity,
      );

      final storage = FakeSettingsStorage(initialAutoBudget: false);
      final settings = SettingsService(
        storage: storage,
        permissionHandler: FakePermissionHandlerService(),
        notificationListenerService: FakeNotificationListenerService(),
        initializeExpenseExtraction: () async {},
      );
      await settings.loadPersistedSettings();

      final budgetRepo = FakeBudgetRepository(initialBudgets: {
        '2026-12': makeBudget(),
      });
      final expensesRepo = FakeExpensesRepository();
      final userBehaviorRepo = FakeUserBehaviorRepository(initial: {
        'guest_user': makeProfile(),
      });
      final goalsRepo = FakeGoalsRepository();
      final analysisRepo = FakeAnalysisRepository();

      final service = BudgetReallocationService(
        budgetRepository: budgetRepo,
        expensesRepository: expensesRepo,
        userBehaviorRepository: userBehaviorRepo,
        goalsRepository: goalsRepo,
        analysisRepository: analysisRepo,
        budgieApiClient: apiClient,
        settingsService: settings,
        reallocateBudgetUseCase: ReallocateBudgetUseCase(
          budgetRepository: budgetRepo,
          expensesRepository: expensesRepo,
          budgetCalculationService: BudgetCalculationService(
            currencyService: CurrencyConversionService(),
          ),
        ),
      );

      // Invalid monthId
      await expectLater(
        service.reallocateBudget('guest_user', '2026-13'),
        throwsA(isA<ReallocationException>()),
      );

      // Missing budget
      await expectLater(
        service.reallocateBudget('guest_user', '2026-11'),
        throwsA(isA<ReallocationException>()),
      );

      // autoBudget == false returns current budget unchanged
      final unchanged = await service.reallocateBudget('guest_user', '2026-12');
      expect(unchanged.categories['food']!.budget, 500);
      expect(budgetRepo.setBudgetCalls, isEmpty);

      // Missing user profile throws
      await settings.updateAutoBudgetSetting(true);
      userBehaviorRepo.profiles.clear();
      await expectLater(
        service.reallocateBudget('guest_user', '2026-12'),
        throwsA(isA<ReallocationException>()),
      );

      // Empty suggestions returns current budget without saving
      userBehaviorRepo.profiles['guest_user'] = makeProfile();
      apiSuggestions = [];
      final noOp = await service.reallocateBudget('guest_user', '2026-12');
      expect(noOp.categories['food']!.budget, 500);
      expect(budgetRepo.setBudgetCalls, isEmpty);

      // High-priority suggestion delegates to ReallocateBudgetUseCase and saves
      apiSuggestions = [
        {
          'fromCategory': 'entertainment',
          'toCategory': 'food',
          'amount': 100,
          'criticality': 'High',
          'reason': 'Need food buffer',
        }
      ];
      final updated = await service.reallocateBudget('guest_user', '2026-12');
      expect(updated.categories['food']!.budget, 600);
      expect(updated.categories['entertainment']!.budget, 200);
      expect(budgetRepo.setBudgetCalls, ['2026-12']);
    });
  });
}
