// ignore_for_file: use_build_context_synchronously
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../app/routing/page_transition.dart';
import '../../core/constants/routes.dart';
import '../../data/infrastructure/services/settings_service.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/dialog_utils.dart';
import '../utils/snackbar_utils.dart';
import '../viewmodels/budget_viewmodel.dart';
import '../viewmodels/expenses_viewmodel.dart';
import '../viewmodels/goals_viewmodel.dart';
import '../widgets/animated_float_button.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/date_picker_button.dart';
import '../widgets/expense_card.dart';
import '../widgets/funding_preview_dialog.dart';
import '../widgets/goal_snapshot_card.dart';
import '../widgets/home_budget_card.dart';
import '../widgets/state_placeholder.dart';
import '../widgets/status_badge.dart';
import 'add_budget_screen.dart';
import 'add_expense_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late DateTime _selectedDate;
  DateFilterMode _filterMode = DateFilterMode.month;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedDate = DateTime.now();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeFilters();
        _refreshData();
        Provider.of<GoalsViewModel>(context, listen: false).init();
        final monthId = _getBudgetMonthId();
        Provider.of<BudgetViewModel>(context, listen: false)
            .refreshBudget(monthId);
      }
    });
  }

  void _initializeFilters() {
    try {
      final vm = Provider.of<ExpensesViewModel>(context, listen: false);
      _selectedDate = vm.getScreenFilterDate('home');
      _filterMode = vm.getFilterMode('home');
      vm.setFilterMode(_filterMode, _selectedDate, screenKey: 'home');
      setState(() {});
    } catch (e) {
      debugPrint('home_screen: Diagnostic output redacted');
      _selectedDate = DateTime.now();
      _filterMode = DateFilterMode.month;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      Provider.of<ExpensesViewModel>(context, listen: false).refreshData();
      Provider.of<BudgetViewModel>(context, listen: false).loadBudget(
        _getMonthIdFromDate(_selectedDate),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _getMonthIdFromDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  String _getBudgetMonthId() {
    switch (_filterMode) {
      case DateFilterMode.day:
      case DateFilterMode.month:
        return _getMonthIdFromDate(_selectedDate);
      case DateFilterMode.year:
        final now = DateTime.now();
        final yearDate = DateTime(_selectedDate.year, now.month, 1);
        return _getMonthIdFromDate(yearDate);
    }
  }

  void _onDateChanged(DateTime newDate) {
    setState(() {
      _selectedDate = newDate;
    });

    try {
      final vm = Provider.of<ExpensesViewModel>(context, listen: false);
      vm.refreshData();
      vm.setFilterMode(_filterMode, _selectedDate, screenKey: 'home');

      final budgetVM = Provider.of<BudgetViewModel>(context, listen: false);
      budgetVM.refreshBudget(_getBudgetMonthId());
    } catch (e) {
      debugPrint('home_screen: Diagnostic output redacted');
    }
  }

  void _onFilterModeChanged(DateFilterMode newMode) {
    setState(() {
      _filterMode = newMode;
    });

    try {
      final vm = Provider.of<ExpensesViewModel>(context, listen: false);
      vm.setFilterMode(_filterMode, _selectedDate, screenKey: 'home');
    } catch (e) {
      debugPrint('home_screen: Diagnostic output redacted');
    }
  }

  void _navigateToBudgetScreen() {
    Navigator.push(
      context,
      PageTransition(
        child: AddBudgetScreen(monthId: _getBudgetMonthId()),
        type: TransitionType.slideRight,
      ),
    ).then((result) {
      if (mounted) {
        _refreshData();
      }
    });
  }

  Widget _buildGoalsQuickAccessCard() {
    return Consumer<GoalsViewModel>(
      builder: (context, goalsVM, _) {
        final activeGoals = goalsVM.goals
            .where((goal) => !goal.isCompleted)
            .toList()
          ..sort((a, b) => a.deadline.compareTo(b.deadline));
        final hasGoals = activeGoals.isNotEmpty;
        final availableSavings = goalsVM.availableSavings;

        if (!hasGoals && availableSavings <= 0) {
          return const SizedBox.shrink();
        }

        final settings = Provider.of<SettingsService>(context, listen: false);
        final currency = settings.currency;
        final summary = hasGoals && availableSavings > 0
            ? '${CurrencyFormatter.formatAmount(availableSavings, currency)} ready to allocate'
            : availableSavings > 0
                ? '${CurrencyFormatter.formatAmount(availableSavings, currency)} saved — add a goal'
                : 'No surplus savings yet';
        final recommendation = goalsVM.goalRecommendations.isNotEmpty
            ? goalsVM.goalRecommendations.first
            : null;

        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.spacingLarge.w,
            vertical: AppConstants.spacingSmall.h,
          ),
          child: GoalSnapshotCard(
            activeGoals: activeGoals.length,
            summary: summary,
            focusGoal: hasGoals ? activeGoals.first : null,
            availableSavings: availableSavings,
            currency: currency,
            recommendation: recommendation,
            canAllocate: hasGoals && availableSavings > 0,
            isAllocating: goalsVM.isFundingGoals,
            onAllocate: () => _handleAllocateSavings(goalsVM),
            onManage: () => Navigator.pushNamed(context, Routes.goals),
            manageLabel: 'Goals',
          ),
        );
      },
    );
  }

  Future<void> _handleAllocateSavings(GoalsViewModel goalsVM) async {
    if (!mounted || goalsVM.isFundingGoals) return;

    if (goalsVM.availableSavings <= 0) {
      DialogUtils.showInfoDialog(
        context,
        title: 'No Savings Available',
        message: 'No surplus savings to allocate yet.',
      );
      return;
    }

    final distribution = await goalsVM.previewFundingDistribution();
    if (!mounted) return;

    if (distribution.isEmpty) {
      DialogUtils.showInfoDialog(
        context,
        title: 'Allocation Not Required',
        message: 'All active goals are already funded.',
      );
      return;
    }

    await showFundingPreviewDialog(
      context: context,
      availableSavings: goalsVM.availableSavings,
      distribution: distribution,
      goals: goalsVM.goals,
      onConfirm: () async {
        final success = await goalsVM.allocateSavingsToGoals();
        if (!mounted) return;

        if (success) {
          SnackbarUtils.showInfo(
            context,
            'Savings allocated to your goals.',
            floating: false,
          );
          await goalsVM.init(force: true);
          setState(() {});
        } else {
          SnackbarUtils.showError(
            context,
            goalsVM.errorMessage ?? 'Unable to allocate savings',
            floating: false,
          );
        }
      },
    );
  }

  Widget _buildBudgetCard() {
    return Consumer<BudgetViewModel>(
      builder: (context, budgetVM, _) {
        return HomeBudgetCard(
          budget: budgetVM.budget,
          selectedDate: _selectedDate,
          filterMode: _filterMode,
          onTap: _navigateToBudgetScreen,
          isLoading: budgetVM.isLoading,
        );
      },
    );
  }

  Widget _buildFilterSection() {
    return DatePickerButton(
      date: _selectedDate,
      themeColor: Theme.of(context).colorScheme.primary,
      prefix: 'Filter by',
      onDateChanged: _onDateChanged,
      filterMode: _filterMode,
      onFilterModeChanged: _onFilterModeChanged,
      showFilterModeSelector: true,
    );
  }

  Future<void> _refreshData() async {
    if (!mounted) return;

    try {
      final expensesVM = Provider.of<ExpensesViewModel>(context, listen: false);
      final budgetVM = Provider.of<BudgetViewModel>(context, listen: false);
      final monthId = _getBudgetMonthId();

      await expensesVM.refreshData();
      expensesVM.setFilterMode(_filterMode, _selectedDate, screenKey: 'home');

      final currentExpenses = _filterMode == DateFilterMode.day
          ? expensesVM.filteredExpenses
          : expensesVM.getExpensesForMonth(
              _selectedDate.year, _selectedDate.month);

      if (mounted) {
        await budgetVM.refreshBudget(monthId);
        if (budgetVM.budget != null && currentExpenses.isNotEmpty) {
          await budgetVM.calculateBudgetRemaining(currentExpenses, monthId);
        }

        final goalsVM = Provider.of<GoalsViewModel>(context, listen: false);
        await goalsVM.init(force: true);

        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint('home_screen: Diagnostic output redacted');
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Error refreshing data: $e',
          duration: const Duration(seconds: 2),
          floating: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpensesViewModel>();
    final expenses = vm.expenses;
    final isLoading = vm.isLoading;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        automaticallyImplyLeading: false,
        title: const Text(AppConstants.homeTitle),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: appColors.borderSubtle),
        ),
      ),
      body: isLoading
          ? Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            )
          : RefreshIndicator(
              color: colorScheme.primary,
              onRefresh: _refreshData,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 6.h),
                    sliver: SliverToBoxAdapter(
                      child: _buildFilterSection(),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildBudgetCard(),
                  ),
                  SliverToBoxAdapter(
                    child: _buildGoalsQuickAccessCard(),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 8.h),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Transactions',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 15.5.sp,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          StatusBadge(
                            label: '${expenses.length}',
                            color: appColors.textSecondary,
                            backgroundColor: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.6),
                            borderColor: appColors.borderSubtle,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  expenses.isEmpty
                      ? SliverPadding(
                          padding: EdgeInsets.all(AppConstants.spacingXLarge.w),
                          sliver: const SliverToBoxAdapter(
                            child: EmptyStateWidget(
                              icon: Icons.receipt_long_outlined,
                              title: 'No expenses yet',
                              subtitle: 'Tap + below to add one.',
                              compact: true,
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              return Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppConstants.spacingLarge.w,
                                ),
                                child: ExpenseCard(
                                  key: ValueKey(expenses[index].id),
                                  expense: expenses[index],
                                  onExpenseUpdated: _refreshData,
                                ),
                              );
                            },
                            childCount: expenses.length,
                          ),
                        ),
                  SliverPadding(
                    padding: EdgeInsets.only(
                      bottom: AppConstants.bottomPaddingWithNavBar.h,
                    ),
                    sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
                  ),
                ],
              ),
            ),
      extendBody: true,
      floatingActionButton: AnimatedFloatButton(
        onPressed: () {
          Navigator.push(
            context,
            PageTransition(
              child: const AddExpenseScreen(),
              type: TransitionType.fadeAndSlideUp,
              settings: const RouteSettings(name: Routes.expenses),
            ),
          ).then((result) {
            if (!mounted || result != true) return;
            _refreshData();
          });
        },
        backgroundColor: colorScheme.primary,
        shape: const CircleBorder(),
        enableFeedback: true,
        reactToRouteChange: true,
        child: Icon(Icons.add_rounded, color: colorScheme.onPrimary),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (idx) {},
      ),
    );
  }
}
