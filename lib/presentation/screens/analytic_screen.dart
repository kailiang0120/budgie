import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../app/routing/page_transition.dart';
import '../../core/constants/routes.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../viewmodels/analysis_viewmodel.dart';
import '../viewmodels/budget_viewmodel.dart';
import '../viewmodels/expenses_viewmodel.dart';
import '../widgets/ai_analysis_dialog.dart';
import '../widgets/animated_float_button.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/category_distribution_card.dart';
import '../widgets/custom_card.dart';
import '../widgets/date_picker_button.dart';
import '../widgets/spending_trends_card.dart';
import '../widgets/state_placeholder.dart';
import 'add_expense_screen.dart';

String formatMonthId(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}';
}

class AnalyticScreen extends StatefulWidget {
  const AnalyticScreen({super.key});

  @override
  State<AnalyticScreen> createState() => _AnalyticScreenState();
}

class _AnalyticScreenState extends State<AnalyticScreen>
    with WidgetsBindingObserver {
  DateTime _selectedDate = DateTime.now();
  String _currentMonthId = '';
  bool _isLoading = false;
  String? _errorMessage;
  bool _isInitialized = false;
  DateFilterMode _filterMode = DateFilterMode.month;
  bool _isDataLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedDate = DateTime.now();
    _currentMonthId = formatMonthId(_selectedDate);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeFilters();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _initializeFilters();
    }
  }

  void _initializeFilters() {
    if (_isInitialized) return;

    try {
      final expensesViewModel =
          Provider.of<ExpensesViewModel>(context, listen: false);
      _selectedDate = expensesViewModel.getScreenFilterDate('analytics');
      _currentMonthId = formatMonthId(_selectedDate);

      expensesViewModel.setSelectedMonth(_selectedDate,
          persist: true, screenKey: 'analytics');
      _isInitialized = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadData();
        }
      });
    } catch (e) {
      debugPrint('analytic_screen: Diagnostic output redacted');
      _selectedDate = DateTime.now();
      _currentMonthId = formatMonthId(_selectedDate);
      _isInitialized = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadData();
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadData();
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

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final expensesViewModel =
          Provider.of<ExpensesViewModel>(context, listen: false);
      final budgetViewModel =
          Provider.of<BudgetViewModel>(context, listen: false);
      _currentMonthId = _getMonthIdFromDate(_selectedDate);

      if (!_isDataLoaded) {
        expensesViewModel.setSelectedMonth(_selectedDate,
            persist: true, screenKey: 'analytics');
        await expensesViewModel.refreshData();
        await budgetViewModel.loadBudget(_currentMonthId);
        await budgetViewModel.refreshBudget(_currentMonthId);

        final currentExpenses = expensesViewModel.getExpensesForMonth(
            _selectedDate.year, _selectedDate.month);
        await budgetViewModel.calculateBudgetRemaining(
            currentExpenses, _currentMonthId);
        _isDataLoaded = true;
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load data: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isDataLoaded = false;
    });

    try {
      final expensesViewModel =
          Provider.of<ExpensesViewModel>(context, listen: false);
      final budgetViewModel =
          Provider.of<BudgetViewModel>(context, listen: false);
      final monthId = _getMonthIdFromDate(_selectedDate);

      await expensesViewModel.refreshData();
      expensesViewModel.setSelectedMonth(_selectedDate,
          persist: true, screenKey: 'analytics');

      await budgetViewModel.loadBudget(monthId);
      await budgetViewModel.refreshBudget(monthId);

      final currentExpenses = expensesViewModel.getExpensesForMonth(
          _selectedDate.year, _selectedDate.month);
      await budgetViewModel.calculateBudgetRemaining(currentExpenses, monthId);

      _isDataLoaded = true;
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to refresh data: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onDateChanged(DateTime newDate) {
    bool dateChanged = false;
    switch (_filterMode) {
      case DateFilterMode.day:
        dateChanged = _selectedDate.year != newDate.year ||
            _selectedDate.month != newDate.month ||
            _selectedDate.day != newDate.day;
        break;
      case DateFilterMode.month:
        dateChanged = _selectedDate.year != newDate.year ||
            _selectedDate.month != newDate.month;
        break;
      case DateFilterMode.year:
        dateChanged = _selectedDate.year != newDate.year;
        break;
    }

    if (!dateChanged) return;

    setState(() {
      _selectedDate = newDate;
      _currentMonthId = formatMonthId(_selectedDate);
      _errorMessage = null;
      _isDataLoaded = false;
    });

    final expensesViewModel =
        Provider.of<ExpensesViewModel>(context, listen: false);
    expensesViewModel.setFilterMode(_filterMode, _selectedDate,
        screenKey: 'analytics');
    _loadData();
  }

  void _onFilterModeChanged(DateFilterMode newMode) {
    if (_filterMode == newMode) return;

    setState(() {
      _filterMode = newMode;
      _isDataLoaded = false;
    });

    final expensesViewModel =
        Provider.of<ExpensesViewModel>(context, listen: false);
    expensesViewModel.setFilterMode(_filterMode, _selectedDate,
        screenKey: 'analytics');
    _loadData();
  }

  void _navigateToLogin() {
    Navigator.pushReplacementNamed(context, Routes.home);
  }

  Widget _buildErrorWidget() {
    final bool isAuthError =
        _errorMessage?.contains('not authenticated') ?? false;

    return ErrorStateWidget(
      icon: isAuthError ? Icons.analytics_rounded : Icons.error_outline,
      title: isAuthError ? 'Sign in required' : 'Unable to load analytics',
      message: isAuthError
          ? 'Sign in to view analytics'
          : _errorMessage ?? 'Error occurred',
      actionLabel: isAuthError ? 'Login' : 'Retry',
      onAction: isAuthError ? _navigateToLogin : _loadData,
    );
  }

  void _showAIAnalysisDialog(BuildContext context) {
    final analysisViewModel =
        Provider.of<AnalysisViewModel>(context, listen: false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => AIAnalysisDialog(
        selectedDate: _selectedDate,
        analysisViewModel: analysisViewModel,
      ),
    ).then((result) {
      if (result == true && mounted) {
        _refreshData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        automaticallyImplyLeading: false,
        title: const Text(AppConstants.analyticsTitle),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: appColors.borderSubtle),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            )
          : _errorMessage != null
              ? _buildErrorWidget()
              : RefreshIndicator(
                  color: colorScheme.primary,
                  onRefresh: _refreshData,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 12.h),
                        sliver: SliverToBoxAdapter(
                          child: DatePickerButton(
                            date: _selectedDate,
                            themeColor: colorScheme.primary,
                            prefix: 'Filter by',
                            onDateChanged: _onDateChanged,
                            filterMode: _filterMode,
                            onFilterModeChanged: _onFilterModeChanged,
                            showFilterModeSelector: true,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        sliver: SliverToBoxAdapter(
                          child: Consumer<AnalysisViewModel>(
                            builder: (context, analysisViewModel, child) {
                              final busy = analysisViewModel.isLoading;
                              return CustomCard(
                                tonal: true,
                                margin: EdgeInsets.only(bottom: 14.h),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 12.h,
                                ),
                                onTap: busy
                                    ? null
                                    : () => _showAIAnalysisDialog(context),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40.r,
                                      height: 40.r,
                                      decoration: BoxDecoration(
                                        color: colorScheme.primary
                                            .withValues(alpha: 0.14),
                                        borderRadius:
                                            BorderRadius.circular(12.r),
                                      ),
                                      child: busy
                                          ? Padding(
                                              padding: EdgeInsets.all(10.r),
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: colorScheme.primary,
                                              ),
                                            )
                                          : Icon(
                                              Icons.auto_awesome_rounded,
                                              color: colorScheme.primary,
                                              size: 20.sp,
                                            ),
                                    ),
                                    SizedBox(width: 12.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            busy
                                                ? 'Analyzing spending...'
                                                : 'Get AI Analysis',
                                            style: TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 14.5.sp,
                                              fontWeight: FontWeight.w600,
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                          SizedBox(height: 2.h),
                                          Text(
                                            'Spending insights & budget tips',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 12.sp,
                                              color: appColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: colorScheme.primary,
                                      size: 20.sp,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
                        sliver: SliverToBoxAdapter(
                          child: CategoryDistributionCard(
                            selectedDate: _selectedDate,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        sliver: SliverToBoxAdapter(
                          child: SpendingTrendsCard(
                            selectedDate: _selectedDate,
                            filterMode: _filterMode,
                          ),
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
        currentIndex: 1,
        onTap: (idx) {},
      ),
    );
  }
}
