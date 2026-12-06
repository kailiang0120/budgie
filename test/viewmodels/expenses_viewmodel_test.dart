import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/data/infrastructure/services/settings_service.dart';
import 'package:budgie/domain/entities/category.dart';
import 'package:budgie/domain/entities/expense.dart';
import 'package:budgie/domain/services/budget_calculation_service.dart';
import 'package:budgie/domain/usecase/budget/refresh_budget_usecase.dart';
import 'package:budgie/domain/usecase/expense/add_expense_usecase.dart';
import 'package:budgie/domain/usecase/expense/calculate_expense_totals_usecase.dart';
import 'package:budgie/domain/usecase/expense/delete_expense_usecase.dart';
import 'package:budgie/domain/usecase/expense/filter_expenses_usecase.dart';
import 'package:budgie/domain/usecase/expense/load_expenses_usecase.dart';
import 'package:budgie/domain/usecase/expense/update_expense_usecase.dart';
import 'package:budgie/presentation/shared/models/date_filter_mode.dart';
import 'package:budgie/presentation/viewmodels/expenses_viewmodel.dart';
import '../helpers/test_fakes.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ExpensesViewModel', () {
    late FakeConnectivityService connectivity;
    late ExpensesViewModel viewModel;

    tearDown(() async {
      viewModel.dispose();
      await connectivity.dispose();
    });

    test('loads local expenses, filters by day/month/year, and computes multi-currency patterns',
        () async {
      connectivity = FakeConnectivityService(initialConnected: true);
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
      await settings.loadPersistedSettings();

      final expensesRepo = FakeExpensesRepository([
        Expense(
          id: '1',
          remark: 'Breakfast',
          amount: 20,
          date: DateTime(2026, 12, 5, 8, 0),
          category: Category.food,
          method: PaymentMethod.cash,
          currency: 'MYR',
        ),
        Expense(
          id: '2',
          remark: 'Cloud',
          amount: 10, // 10 USD = 40 MYR
          date: DateTime(2026, 12, 5, 18, 0),
          category: Category.utilities,
          method: PaymentMethod.card,
          currency: 'USD',
        ),
        Expense(
          id: '3',
          remark: 'Nov Rent',
          amount: 500,
          date: DateTime(2026, 11, 1),
          category: Category.rental,
          method: PaymentMethod.bankTransfer,
          currency: 'MYR',
        ),
        Expense(
          id: '4',
          remark: 'Last year',
          amount: 99,
          date: DateTime(2025, 12, 5),
          category: Category.others,
          method: PaymentMethod.cash,
          currency: 'MYR',
        ),
      ]);

      final refreshBudget = RefreshBudgetUseCase(
        budgetRepository: FakeBudgetRepository(),
        expensesRepository: expensesRepo,
        budgetCalculationService:
            BudgetCalculationService(currencyService: currencyService),
      );

      viewModel = ExpensesViewModel(
        expensesRepository: expensesRepo,
        connectivityService: connectivity,
        settingsService: settings,
        currencyConversionService: currencyService,
        addExpenseUseCase: AddExpenseUseCase(
          expensesRepository: expensesRepo,
          refreshBudgetUseCase: refreshBudget,
        ),
        updateExpenseUseCase: UpdateExpenseUseCase(
          expensesRepository: expensesRepo,
          refreshBudgetUseCase: refreshBudget,
        ),
        deleteExpenseUseCase: DeleteExpenseUseCase(
          expensesRepository: expensesRepo,
          refreshBudgetUseCase: refreshBudget,
        ),
        loadExpensesUseCase:
            LoadExpensesUseCase(expensesRepository: expensesRepo),
        filterExpensesUseCase: FilterExpensesUseCase(),
        calculateExpenseTotalsUseCase: CalculateExpenseTotalsUseCase(
          settingsService: settings,
          currencyConversionService: currencyService,
        ),
      );

      await viewModel.refreshData();
      // Default month filter is the current month (2026-12: 2 expenses)
      expect(viewModel.expenses.length, 2);
      viewModel.resetMonthFilter();
      expect(viewModel.expenses.length, 4);

      // Month filter (2026-12 -> 2 expenses)
      viewModel.setFilterMode(DateFilterMode.month, DateTime(2026, 12, 5));
      expect(viewModel.filteredExpenses.map((e) => e.id).toList(), ['1', '2']);

      // Day filter (2026-12-05 -> 2 expenses; 2026-12-06 -> 0 expenses)
      viewModel.setFilterMode(DateFilterMode.day, DateTime(2026, 12, 5));
      expect(viewModel.filteredExpenses.length, 2);
      viewModel.setFilterMode(DateFilterMode.day, DateTime(2026, 12, 6));
      expect(viewModel.filteredExpenses, isEmpty);

      // Year filter (2026 -> 3 expenses)
      viewModel.setFilterMode(DateFilterMode.year, DateTime(2026, 1, 1));
      expect(viewModel.filteredExpenses.map((e) => e.id).toList(),
          ['1', '2', '3']);

      // Daily pattern for 2026-12 converts USD to MYR: day 5 = 20 + 40 = 60
      final daily =
          await viewModel.calculateDailySpendingPattern(DateTime(2026, 12, 1));
      expect(daily[5], 60.0);
      expect(daily[1], 0.0);

      // Yearly pattern for 2026: month 11 = 500, month 12 = 60
      final yearly = await viewModel.calculateYearlySpendingPattern(2026);
      expect(yearly[11], 500.0);
      expect(yearly[12], 60.0);
    });
  });
}
