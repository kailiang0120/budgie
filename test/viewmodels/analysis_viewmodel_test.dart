import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:budgie/data/infrastructure/services/budgie_api_client.dart';
import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/data/infrastructure/services/settings_service.dart';
import 'package:budgie/domain/entities/budget.dart';
import 'package:budgie/domain/entities/category.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/entities/user_behavior_profile.dart';
import 'package:budgie/domain/services/budget_calculation_service.dart';
import 'package:budgie/domain/services/budget_reallocation_service.dart';
import 'package:budgie/domain/services/spending_behavior_analysis_service.dart';
import 'package:budgie/domain/usecase/budget/reallocate_budget_usecase.dart';
import 'package:budgie/presentation/viewmodels/analysis_viewmodel.dart';
import '../helpers/test_fakes.dart';

void main() {
  UserBehaviorProfile makeProfile() {
    final now = DateTime(2026, 1, 1);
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
      isComplete: true,
    );
  }

  group('AnalysisViewModel', () {
    test('rejects future month, clamps asOfDate, formats utilizationRate once, checks health, and applies recommendations',
        () async {
      final connectivity = FakeConnectivityService(initialConnected: true);
      var healthSpendingOk = false;
      DateTime? sentAnalysisDate;

      final apiClient = BudgieApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/spending-behavior/health')) {
            return http.Response(
              jsonEncode({
                'status': healthSpendingOk ? 'healthy' : 'unhealthy',
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/health')) {
            return http.Response(jsonEncode({'status': 'healthy'}), 200);
          }
          if (request.url.path.endsWith('/spending-behavior/analyze')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            sentAnalysisDate = DateTime.parse(body['analysisDate'] as String);
            return http.Response(
              jsonEncode({
                'categoryInsights': [
                  {
                    'categoryName': 'food',
                    'budgetAmount': 500,
                    'spentAmount': 250,
                    'utilizationRate': 50.0,
                    'status': 'on_track',
                    'insight': 'Balanced',
                  }
                ],
                'keyInsights': ['Steady'],
                'actionableRecommendations': ['Keep going'],
                'summary': 'Looks good',
                'metadata': {},
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/budget-reallocation/analyze')) {
            return http.Response(
              jsonEncode({
                'suggestions': [
                  {
                    'fromCategory': 'entertainment',
                    'toCategory': 'food',
                    'amount': 50,
                    'criticality': 'High',
                    'reason': 'Rebalance',
                  }
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
        connectivityService: connectivity,
      );

      final budgetRepo = FakeBudgetRepository(initialBudgets: {
        '2025-01': Budget(
          total: 1000,
          left: 1000,
          categories: {
            'food': CategoryBudget(budget: 500, left: 500),
            'entertainment': CategoryBudget(budget: 300, left: 300),
          },
          saving: 200,
          currency: 'MYR',
        ),
      });
      final expensesRepo = FakeExpensesRepository(
        List.generate(
          10,
          (i) => Expense(
            id: 'e$i',
            remark: 'Meal $i',
            amount: 25,
            date: DateTime(2025, 1, i + 1),
            category: Category.food,
            method: PaymentMethod.cash,
          ),
        ),
      );
      final userBehaviorRepo = FakeUserBehaviorRepository(initial: {
        'guest_user': makeProfile(),
      });
      final goalsRepo = FakeGoalsRepository();
      final analysisRepo = FakeAnalysisRepository();
      final settings = SettingsService(
        storage: FakeSettingsStorage(initialAutoBudget: true),
        permissionHandler: FakePermissionHandlerService(),
        notificationListenerService: FakeNotificationListenerService(),
        initializeExpenseExtraction: () async {},
      );
      final reallocateUseCase = ReallocateBudgetUseCase(
        budgetRepository: budgetRepo,
        expensesRepository: expensesRepo,
        budgetCalculationService: BudgetCalculationService(
          currencyService: CurrencyConversionService(),
        ),
      );

      final viewModel = AnalysisViewModel(
        spendingBehaviorService: SpendingBehaviorAnalysisService(
          apiClient: apiClient,
          connectivityService: connectivity,
        ),
        budgetReallocationService: BudgetReallocationService(
          budgetRepository: budgetRepo,
          expensesRepository: expensesRepo,
          userBehaviorRepository: userBehaviorRepo,
          goalsRepository: goalsRepo,
          analysisRepository: analysisRepo,
          budgieApiClient: apiClient,
          settingsService: settings,
          reallocateBudgetUseCase: reallocateUseCase,
        ),
        expensesRepository: expensesRepo,
        budgetRepository: budgetRepo,
        userBehaviorRepository: userBehaviorRepo,
        goalsRepository: goalsRepo,
        analysisRepository: analysisRepo,
        settingsService: settings,
        apiClient: apiClient,
        reallocateBudgetUseCase: reallocateUseCase,
      );

      // Future month rejected
      final futureMonth = DateTime(DateTime.now().year + 1, 1, 15);
      await viewModel.analyzeSpendingBehavior(selectedDate: futureMonth);
      expect(viewModel.errorMessage, contains('future month'));

      // Past month (Jan 2025): asOfDate clamps to monthEnd (2025-01-31)
      await viewModel.analyzeSpendingBehavior(
          selectedDate: DateTime(2025, 1, 5));
      expect(viewModel.errorMessage, isNull);
      expect(sentAnalysisDate, DateTime(2025, 1, 31));
      expect(viewModel.getFormattedSpendingResponse(), contains('50.0%'));
      expect(viewModel.getFormattedSpendingResponse(),
          isNot(contains('5000.0%')));

      // checkApiHealth sets error when spending_behavior != true
      healthSpendingOk = false;
      await viewModel.checkApiHealth();
      expect(viewModel.errorMessage, isNotNull);

      healthSpendingOk = true;
      await viewModel.checkApiHealth();
      expect(viewModel.errorMessage, isNull);

      // Reallocation recommendations + applyBudgetRecommendations
      await viewModel.analyzeBudgetReallocation(
          selectedDate: DateTime(2025, 1, 5));
      expect(viewModel.reallocationResult?.suggestions.length, 1);

      final applied = await viewModel.applyBudgetRecommendations(
          selectedDate: DateTime(2025, 1, 5));
      expect(applied, isTrue);
      final updatedBudget = await budgetRepo.getBudget('2025-01');
      expect(updatedBudget!.categories['food']!.budget, 550);
      expect(updatedBudget.categories['entertainment']!.budget, 250);
    });
  });
}
