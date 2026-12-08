import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;
import '../../domain/entities/financial_goal.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/dialog_utils.dart';
import '../utils/snackbar_utils.dart';
import '../viewmodels/goals_viewmodel.dart';
import '../widgets/animated_float_button.dart';
import '../widgets/app_progress_bar.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/funding_preview_dialog.dart';
import '../widgets/goal_card.dart';
import '../widgets/goal_form_dialog.dart';
import '../widgets/goal_history_card.dart';
import '../widgets/goal_snapshot_card.dart';
import '../widgets/state_placeholder.dart';
import '../widgets/status_badge.dart';
import '../widgets/submit_button.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen>
    with SingleTickerProviderStateMixin {
  static const int _maxActiveGoals = 3;

  bool _loading = false;
  late TabController _tabController;
  late GoalsViewModel _goalsViewModel;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _goalsViewModel = di.sl<GoalsViewModel>();
    _loadGoalsData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _activeCurrency() {
    if (di.sl.isRegistered<SettingsService>()) {
      return di.sl<SettingsService>().currency;
    }
    return 'MYR';
  }

  Future<void> _loadGoalsData() async {
    setState(() {
      _loading = true;
    });

    try {
      await _goalsViewModel.init(force: true);
    } catch (e) {
      debugPrint('GoalsScreen: Error loading goals data');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _showAddGoalDialog() async {
    final canAddMore = await _goalsViewModel.canAddMoreGoals();
    if (!mounted) return;

    if (!canAddMore) {
      DialogUtils.showInfoDialog(
        context,
        title: 'Goal Limit Reached',
        message: 'Max $_maxActiveGoals active goals. Complete or remove one first.',
      );
      return;
    }

    showGoalFormDialog(
      context: context,
      onSave: (goal) async {
        await _goalsViewModel.saveGoal(goal);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ChangeNotifierProvider.value(
      value: _goalsViewModel,
      child: Consumer<GoalsViewModel>(
        builder: (context, goalsViewModel, _) {
          final isBusy = _loading || goalsViewModel.isLoading;
          final canShowFab =
              !isBusy && goalsViewModel.goals.length < _maxActiveGoals;

          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            appBar: _buildAppBar(context),
            body: SafeArea(
              child: isBusy
                  ? Center(
                      child:
                          CircularProgressIndicator(color: colorScheme.primary),
                    )
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildActiveGoalsTab(goalsViewModel),
                        _buildHistoryTab(goalsViewModel),
                      ],
                    ),
            ),
            extendBody: true,
            floatingActionButton: canShowFab
                ? AnimatedFloatButton(
                    onPressed: _showAddGoalDialog,
                    backgroundColor: colorScheme.primary,
                    shape: const CircleBorder(),
                    enableFeedback: true,
                    reactToRouteChange: true,
                    child: Icon(
                      Icons.add_rounded,
                      color: colorScheme.onPrimary,
                    ),
                  )
                : null,
            floatingActionButtonLocation:
                canShowFab ? FloatingActionButtonLocation.centerDocked : null,
            bottomNavigationBar: BottomNavBar(
              currentIndex: 2,
              onTap: (idx) {},
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return AppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      automaticallyImplyLeading: false,
      title: const Text(AppConstants.goalsTitle),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(44.h),
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              labelColor: colorScheme.primary,
              unselectedLabelColor: appColors.textSecondary,
              indicatorColor: colorScheme.primary,
              indicatorWeight: 2.5,
              labelStyle: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(text: 'Active Goals'),
                Tab(text: 'History'),
              ],
            ),
            Divider(height: 1, color: appColors.borderSubtle),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveGoalsTab(GoalsViewModel goalsViewModel) {
    final activeGoals = goalsViewModel.goals
        .where((goal) => !goal.isCompleted)
        .toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));

    if (activeGoals.isEmpty) {
      return _buildEmptyGoalsState();
    }

    final currency = _activeCurrency();
    final availableSavings = goalsViewModel.availableSavings;
    final canAllocate = availableSavings > 0 && activeGoals.isNotEmpty;
    final summary = canAllocate
        ? '${CurrencyFormatter.formatAmount(availableSavings, currency)} ready to allocate'
        : 'No surplus savings yet';
    final recommendation = goalsViewModel.goalRecommendations.isNotEmpty
        ? goalsViewModel.goalRecommendations.first
        : null;

    return RefreshIndicator(
      onRefresh: () async => goalsViewModel.init(force: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 0),
            sliver: SliverToBoxAdapter(
              child: GoalSnapshotCard(
                activeGoals: activeGoals.length,
                summary: summary,
                focusGoal: activeGoals.first,
                availableSavings: availableSavings,
                currency: currency,
                recommendation: recommendation,
                canAllocate: canAllocate,
                isAllocating: goalsViewModel.isFundingGoals,
                onAllocate: () => _handleAllocateSavings(goalsViewModel),
                onManage: canAllocate
                    ? () => _showCustomFundingDialog(context, goalsViewModel)
                    : _showAddGoalDialog,
                manageLabel: canAllocate
                    ? 'Custom'
                    : (goalsViewModel.goals.length < _maxActiveGoals
                        ? 'Add Goal'
                        : 'Manage'),
                manageIcon: canAllocate
                    ? Icons.tune_rounded
                    : (goalsViewModel.goals.length < _maxActiveGoals
                        ? Icons.add_circle_outline_rounded
                        : Icons.flag_circle_outlined),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
            sliver: SliverToBoxAdapter(
              child: _buildStatisticsSection(context, goalsViewModel, currency),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
            sliver: SliverToBoxAdapter(
              child: _buildFinancialGoalsList(context, goalsViewModel, currency),
            ),
          ),
          if (goalsViewModel.goalRecommendations.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
              sliver: SliverToBoxAdapter(
                child: _buildRecommendationsSection(
                  context,
                  goalsViewModel,
                  currency,
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(height: AppConstants.bottomPaddingWithNavBar.h),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyGoalsState() {
    return EmptyStateWidget(
      icon: Icons.savings_rounded,
      title: 'No Goals Yet',
      subtitle: 'Start saving toward a goal.',
      actionLabel: 'Add Goal',
      actionIcon: Icons.add_rounded,
      onAction: _showAddGoalDialog,
    );
  }

  Widget _buildHistoryTab(GoalsViewModel goalsViewModel) {
    final currency = _activeCurrency();
    if (goalsViewModel.isHistoryLoading && goalsViewModel.goalHistory.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    if (goalsViewModel.goalHistory.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.history_rounded,
        title: 'No Completed Goals',
        subtitle: 'Completed goals appear here.',
      );
    }

    return RefreshIndicator(
      onRefresh: () async => goalsViewModel.loadGoalHistory(),
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16.w,
          14.h,
          16.w,
          AppConstants.bottomPaddingWithNavBar.h,
        ),
        itemCount: goalsViewModel.goalHistory.length,
        itemBuilder: (context, index) {
          final history = goalsViewModel.goalHistory[index];
          return Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: GoalHistoryCard(
              history: history,
              currency: currency,
              onTap: () {
                DialogUtils.showInfoDialog(
                  context,
                  title: history.title,
                  message:
                      'Goal completed on ${DateFormat('d MMM yyyy').format(history.completedDate)}',
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatisticsSection(
      BuildContext context, GoalsViewModel goalsViewModel, String currency) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final totalTargetAmount =
        goalsViewModel.goals.fold(0.0, (sum, goal) => sum + goal.targetAmount);
    final totalCurrentAmount =
        goalsViewModel.goals.fold(0.0, (sum, goal) => sum + goal.currentAmount);
    final overallProgress =
        totalTargetAmount > 0 ? (totalCurrentAmount / totalTargetAmount) : 0.0;

    return CustomCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Goals Overview',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              StatusBadge(
                label: '${goalsViewModel.goals.length}/$_maxActiveGoals Goals',
                color: colorScheme.primary,
                compact: true,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          AppProgressBar(
            value: overallProgress.clamp(0.0, 1.0),
            color: colorScheme.primary,
            height: 6.5,
          ),
          SizedBox(height: 8.h),
          Text(
            '${(overallProgress * 100).round()}% Complete',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12.sp,
              fontFeatures: AppTheme.tabularFigures,
              color: colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.35 : 0.5,
              ),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    label: 'Saved',
                    value: CurrencyFormatter.formatAmount(
                        totalCurrentAmount, currency),
                    valueColor: appColors.success,
                    labelColor: appColors.textSecondary,
                  ),
                ),
                Container(
                  width: 1,
                  height: 26.h,
                  color: appColors.borderSubtle,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: 12.w),
                    child: _buildStatItem(
                      label: 'Target',
                      value: CurrencyFormatter.formatAmount(
                          totalTargetAmount, currency),
                      valueColor: colorScheme.onSurface,
                      labelColor: appColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required Color valueColor,
    required Color labelColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 11.sp,
            color: labelColor,
          ),
        ),
        SizedBox(height: 2.h),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationsSection(
      BuildContext context, GoalsViewModel goalsViewModel, String currency) {
    final recommendations = goalsViewModel.goalRecommendations;
    if (recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 2.w, bottom: 10.h),
          child: Text(
            'Suggested Goals',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        ...recommendations.map((recommendation) {
          final months = (recommendation.suggestedDuration.inDays / 30).round();
          return CustomCard(
            margin: EdgeInsets.only(bottom: 12.h),
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40.r,
                      height: 40.r,
                      decoration: BoxDecoration(
                        color: recommendation.icon.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        recommendation.icon.icon,
                        color: recommendation.icon.color,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recommendation.title,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            recommendation.description,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12.5.sp,
                              color: appColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: [
                    StatusBadge(
                      label:
                          'Target: ${CurrencyFormatter.formatAmount(recommendation.suggestedAmount, currency)}',
                      color: colorScheme.primary,
                      compact: true,
                    ),
                    StatusBadge(
                      label: months <= 1 ? '1 month' : '$months months',
                      color: appColors.textSecondary,
                      backgroundColor: colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.6),
                      borderColor: appColors.borderSubtle,
                      compact: true,
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                Row(
                  children: [
                    Expanded(
                      child: SubmitButton.outlined(
                        text: 'Why?',
                        height: 42,
                        onPressed: () => _showRecommendationDetails(
                          context,
                          recommendation,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      flex: 2,
                      child: SubmitButton(
                        text: 'Apply',
                        isLoading: false,
                        height: 42,
                        onPressed: () =>
                            _applyRecommendationTemplate(recommendation),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _showRecommendationDetails(
      BuildContext context, GoalRecommendation recommendation) {
    DialogUtils.showInfoDialog(
      context,
      title: recommendation.title,
      message: recommendation.rationale,
    );
  }

  Future<void> _applyRecommendationTemplate(
      GoalRecommendation recommendation) async {
    final suggestedDeadline =
        DateTime.now().add(recommendation.suggestedDuration);

    await showGoalFormDialog(
      context: context,
      initialTitle: recommendation.title,
      initialTargetAmount: recommendation.suggestedAmount,
      initialDeadline: suggestedDeadline,
      initialIcon: recommendation.icon,
      onSave: (goal) async {
        final success = await _goalsViewModel.saveGoal(goal);
        if (!mounted) return;
        if (success) {
          SnackbarUtils.showInfo(
            context,
            'Goal "${goal.title}" created from template.',
            floating: false,
          );
        } else {
          SnackbarUtils.showError(
            context,
            'Unable to create goal from template.',
            floating: false,
          );
        }
      },
    );
  }

  Widget _buildFinancialGoalsList(
      BuildContext context, GoalsViewModel goalsViewModel, String currency) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 2.w, bottom: 10.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Goals',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              if (goalsViewModel.goals.length < _maxActiveGoals)
                TextButton.icon(
                  onPressed: _showAddGoalDialog,
                  icon: Icon(Icons.add_rounded, size: 17.sp),
                  label: const Text('Add Goal'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ),
        ...goalsViewModel.goals.map((goal) {
          return Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: GoalCard(
              goal: goal,
              currency: currency,
              onTap: () => _showGoalDetails(context, goal, currency),
              onEdit: () => _showEditGoalDialog(goal),
              onDelete: () => _showDeleteConfirmation(goal),
              onComplete: () => _showCompleteConfirmation(goal),
            ),
          );
        }),
      ],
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

  void _showCustomFundingDialog(
      BuildContext context, GoalsViewModel goalsViewModel) {
    final amountController = TextEditingController();
    final double maxAmount = goalsViewModel.availableSavings;
    final currency = _activeCurrency();
    final appColors = context.appColors;
    String? errorText;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38.r,
                      height: 38.r,
                      decoration: BoxDecoration(
                        color: appColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11.r),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        color: appColors.success,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        'Fund Your Goals',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: appColors.success.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: appColors.success.withValues(alpha: 0.22),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Available',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatAmount(maxAmount, currency),
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                          color: appColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                CustomTextField.currency(
                  controller: amountController,
                  labelText: 'Amount to Allocate',
                  hintText: 'Enter amount',
                  errorText: errorText,
                  currencySymbol: currency,
                  isRequired: true,
                  onChanged: (_) {
                    if (errorText != null) {
                      setDialogState(() => errorText = null);
                    }
                  },
                ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    _buildQuickAmountButton(
                        amountController, maxAmount * 0.25, '25%'),
                    SizedBox(width: 6.w),
                    _buildQuickAmountButton(
                        amountController, maxAmount * 0.5, '50%'),
                    SizedBox(width: 6.w),
                    _buildQuickAmountButton(
                        amountController, maxAmount * 0.75, '75%'),
                    SizedBox(width: 6.w),
                    _buildQuickAmountButton(
                        amountController, maxAmount, 'All'),
                  ],
                ),
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Expanded(
                      child: SubmitButton.outlined(
                        text: AppConstants.cancelButtonText,
                        height: 44,
                        onPressed: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      flex: 2,
                      child: SubmitButton(
                        text: 'Preview',
                        isLoading: false,
                        color: appColors.success,
                        foregroundColor: appColors.onSuccess,
                        height: 44,
                        onPressed: () {
                          final amount = double.tryParse(amountController.text);
                          if (amount == null || amount <= 0) {
                            setDialogState(() =>
                                errorText = 'Enter a positive amount');
                            return;
                          }
                          if (amount > maxAmount) {
                            setDialogState(() => errorText =
                                'Exceeds available savings');
                            return;
                          }
                          Navigator.pop(dialogContext);
                          _allocateCustomAmount(
                              context, goalsViewModel, amount, currency);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(amountController.dispose);
  }

  Widget _buildQuickAmountButton(
      TextEditingController controller, double amount, String label) {
    return Expanded(
      child: OutlinedButton(
        onPressed: () => controller.text = amount.toStringAsFixed(2),
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _allocateCustomAmount(BuildContext context,
      GoalsViewModel goalsViewModel, double amount, String currency) async {
    final ctx = context;
    final distribution =
        await goalsViewModel.previewCustomFundingDistribution(amount);

    if (!mounted || !ctx.mounted) return;

    if (distribution.isEmpty) {
      DialogUtils.showInfoDialog(
        ctx,
        title: 'No Allocation Possible',
        message: 'Unable to allocate the specified amount to your goals.',
      );
      return;
    }

    showFundingPreviewDialog(
      context: ctx,
      availableSavings: amount,
      distribution: distribution,
      goals: goalsViewModel.goals,
      onConfirm: () async {
        final success =
            await goalsViewModel.allocateCustomSavingsToGoals(amount);
        if (!mounted || !ctx.mounted) return;
        _showFundingResult(
            ctx, success, amount, currency, goalsViewModel.errorMessage);
      },
    );
  }

  void _showFundingResult(BuildContext context, bool success, double amount,
      String currency, String? errorMessage) {
    final ctx = context;
    if (!mounted || !ctx.mounted) return;
    if (success) {
      SnackbarUtils.showSuccess(
        ctx,
        'Successfully allocated ${CurrencyFormatter.formatAmount(amount, currency)} to your goals!',
      );
    } else {
      SnackbarUtils.showError(
        ctx,
        errorMessage ?? 'Failed to allocate savings',
      );
    }
  }

  void _showGoalDetails(
      BuildContext context, FinancialGoal goal, String currency) {
    DialogUtils.showInfoDialog(
      context,
      title: goal.title,
      message:
          'Target: ${CurrencyFormatter.formatAmount(goal.targetAmount, currency)}\n'
          'Current: ${CurrencyFormatter.formatAmount(goal.currentAmount, currency)}\n'
          'Progress: ${goal.progressPercentage}%\n'
          'Days remaining: ${goal.daysRemaining}',
    );
  }

  void _showEditGoalDialog(FinancialGoal goal) {
    showGoalFormDialog(
      context: context,
      goal: goal,
      onSave: (updatedGoal) async {
        await _goalsViewModel.updateGoal(updatedGoal);
      },
    );
  }

  Future<void> _showDeleteConfirmation(FinancialGoal goal) async {
    final confirmed = await DialogUtils.showDeleteConfirmation(
      context,
      title: 'Delete Goal',
      content: 'Delete "${goal.title}"? This cannot be undone.',
    );
    if (confirmed && mounted) {
      await _goalsViewModel.deleteGoal(goal.id);
    }
  }

  Future<void> _showCompleteConfirmation(FinancialGoal goal) async {
    final confirmed = await DialogUtils.showConfirmationDialog(
      context,
      title: 'Complete Goal',
      content: 'Mark "${goal.title}" complete and move to history?',
      confirmText: 'Complete',
      confirmColor: context.appColors.success,
      icon: Icons.check_circle_outline,
    );
    if (confirmed == true && mounted) {
      await _goalsViewModel.completeGoal(goal.id);
    }
  }
}
