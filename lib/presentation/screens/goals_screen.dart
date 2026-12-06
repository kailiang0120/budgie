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
        message:
            'You can only have $_maxActiveGoals active goals at a time. Please complete or delete an existing goal before adding a new one.',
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
                      child: CircularProgressIndicator(
                        color: colorScheme.primary,
                      ),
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
                      Icons.flag_rounded,
                      color: colorScheme.onPrimary,
                    ),
                  )
                : null,
            floatingActionButtonLocation:
                canShowFab ? FloatingActionButtonLocation.centerDocked : null,
            bottomNavigationBar: BottomNavBar(
              currentIndex: 2,
              onTap: (idx) {
                // Navigation handled in BottomNavBar
              },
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
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Text(
        AppConstants.goalsTitle,
        style: TextStyle(
          color: theme.textTheme.titleLarge?.color,
          fontSize: AppConstants.textSizeXXLarge.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(AppConstants.componentHeightStandard.h),
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              labelColor: colorScheme.primary,
              unselectedLabelColor: appColors.textSecondary,
              indicatorColor: colorScheme.primary,
              labelStyle: TextStyle(
                fontSize: AppConstants.textSizeMedium.sp,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: TextStyle(
                fontSize: AppConstants.textSizeMedium.sp,
                fontWeight: FontWeight.normal,
              ),
              tabs: const [
                Tab(text: 'Active Goals'),
                Tab(text: 'History'),
              ],
            ),
            Container(
              color: theme.dividerColor,
              height: 0.5.h,
            ),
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

    final currency = di.sl<SettingsService>().currency;
    final availableSavings = goalsViewModel.availableSavings;
    final canAllocate = availableSavings > 0 && activeGoals.isNotEmpty;
    final summary = canAllocate
        ? 'You have ${CurrencyFormatter.formatAmount(availableSavings, currency)} ready to allocate.'
        : 'No surplus savings awaiting allocation. Keep tracking your budget to free up funds.';
    final recommendation = goalsViewModel.goalRecommendations.isNotEmpty
        ? goalsViewModel.goalRecommendations.first
        : null;

    return RefreshIndicator(
      onRefresh: () async {
        await goalsViewModel.init(force: true);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: AppConstants.screenPaddingHorizontal.add(
              EdgeInsets.only(top: AppConstants.spacingLarge.h),
            ),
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
                onManage: _showAddGoalDialog,
                manageLabel: goalsViewModel.goals.length < _maxActiveGoals
                    ? 'Add Goal'
                    : 'Manage Goals',
                manageIcon: goalsViewModel.goals.length < _maxActiveGoals
                    ? Icons.add_circle
                    : Icons.flag_circle,
              ),
            ),
          ),
          SliverPadding(
            padding: AppConstants.screenPaddingHorizontal.add(
              EdgeInsets.only(top: AppConstants.spacingLarge.h),
            ),
            sliver: SliverToBoxAdapter(
              child: _buildStatisticsSection(context, goalsViewModel),
            ),
          ),
          if (goalsViewModel.hasSavingsToAllocate)
            SliverPadding(
              padding: AppConstants.screenPaddingHorizontal.add(
                EdgeInsets.only(top: AppConstants.spacingLarge.h),
              ),
              sliver: SliverToBoxAdapter(
                child: _buildFundingSection(context, goalsViewModel),
              ),
            ),
          if (goalsViewModel.goalRecommendations.isNotEmpty)
            SliverPadding(
              padding: AppConstants.screenPaddingHorizontal.add(
                EdgeInsets.only(top: AppConstants.spacingLarge.h),
              ),
              sliver: SliverToBoxAdapter(
                child: _buildRecommendationsSection(context, goalsViewModel),
              ),
            ),
          SliverPadding(
            padding: AppConstants.screenPaddingHorizontal.add(
              EdgeInsets.only(top: AppConstants.spacingLarge.h),
            ),
            sliver: SliverToBoxAdapter(
              child: _buildFinancialGoalsList(context, goalsViewModel),
            ),
          ),
          if (goalsViewModel.goals.length < _maxActiveGoals)
            SliverPadding(
              padding: AppConstants.screenPaddingHorizontal.add(
                EdgeInsets.only(top: AppConstants.spacingLarge.h),
              ),
              sliver: SliverToBoxAdapter(
                child: _buildAddGoalSection(),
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
      title: 'No Financial Goals Yet',
      subtitle:
          'Create your first goal to start saving towards your dreams and aspirations.',
      actionLabel: 'Create Your First Goal',
      actionIcon: Icons.add_rounded,
      onAction: _showAddGoalDialog,
    );
  }

  Widget _buildHistoryTab(GoalsViewModel goalsViewModel) {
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
        title: 'No Completed Goals Yet',
        subtitle:
            'Your completed goals will appear here as a record of your achievements.',
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await goalsViewModel.loadGoalHistory();
      },
      child: ListView.builder(
        padding: EdgeInsets.only(
          left: AppConstants.spacingLarge.w,
          right: AppConstants.spacingLarge.w,
          top: AppConstants.spacingLarge.h,
          bottom: AppConstants.bottomPaddingWithNavBar.h,
        ),
        itemCount: goalsViewModel.goalHistory.length,
        itemBuilder: (context, index) {
          final history = goalsViewModel.goalHistory[index];
          return Padding(
            padding: AppConstants.cardMarginStandard,
            child: GoalHistoryCard(
              history: history,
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
      BuildContext context, GoalsViewModel goalsViewModel) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final totalTargetAmount =
        goalsViewModel.goals.fold(0.0, (sum, goal) => sum + goal.targetAmount);
    final totalCurrentAmount =
        goalsViewModel.goals.fold(0.0, (sum, goal) => sum + goal.currentAmount);
    final overallProgress =
        totalTargetAmount > 0 ? (totalCurrentAmount / totalTargetAmount) : 0.0;

    return Padding(
      padding: AppConstants.screenPaddingHorizontal,
      child: Column(
        children: [
          CustomCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Goals Overview',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeXLarge.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    StatusBadge(
                      label:
                          '${goalsViewModel.goals.length}/$_maxActiveGoals Goals',
                      color: colorScheme.primary,
                    ),
                  ],
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                AppProgressBar(
                  value: overallProgress.clamp(0.0, 1.0),
                  borderRadius: AppConstants.borderRadiusLarge,
                  gradient: LinearGradient(
                    colors: [
                      colorScheme.primary,
                      colorScheme.primary.withValues(alpha: 0.8),
                    ],
                  ),
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                Text(
                  '${(overallProgress * 100).round()}% Complete',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeSmall.sp,
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  'Saved',
                  CurrencyFormatter.formatAmount(totalCurrentAmount, 'MYR'),
                  Icons.savings_rounded,
                  appColors.success,
                ),
              ),
              SizedBox(width: AppConstants.spacingSmall.w),
              Expanded(
                child: _buildStatCard(
                  context,
                  'Target',
                  CurrencyFormatter.formatAmount(totalTargetAmount, 'MYR'),
                  Icons.flag_rounded,
                  appColors.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return CustomCard(
      padding: AppConstants.containerPaddingMedium,
      child: Column(
        children: [
          Icon(
            icon,
            size: AppConstants.iconSizeLarge.sp,
            color: color,
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          Text(
            title,
            style: TextStyle(
              fontSize: AppConstants.textSizeSmall.sp,
              color: context.appColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: AppConstants.spacingXSmall.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: AppConstants.textSizeSmall.sp,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFundingSection(
      BuildContext context, GoalsViewModel goalsViewModel) {
    final appColors = context.appColors;

    return Padding(
      padding: AppConstants.screenPaddingHorizontal,
      child: CustomCard(
        padding: EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(AppConstants.borderRadiusLarge.r),
            gradient: LinearGradient(
              colors: [
                appColors.success
                    .withValues(alpha: AppConstants.opacityOverlay),
                appColors.success.withValues(alpha: 0.05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: AppConstants.containerPaddingLarge,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: AppConstants.containerPaddingMedium,
                      decoration: BoxDecoration(
                        color: appColors.success.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        color: appColors.success,
                        size: AppConstants.iconSizeLarge.sp,
                      ),
                    ),
                    SizedBox(width: AppConstants.spacingMedium.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Savings Available',
                            style: TextStyle(
                              fontSize: AppConstants.textSizeLarge.sp,
                              fontWeight: FontWeight.bold,
                              color: appColors.success,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatAmount(
                                goalsViewModel.availableSavings, 'MYR'),
                            style: TextStyle(
                              fontSize: AppConstants.textSizeXLarge.sp,
                              fontWeight: FontWeight.bold,
                              color: appColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppConstants.spacingLarge.h),
                Text(
                  'Fund your goals with last month\'s savings automatically allocated based on priority.',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeMedium.sp,
                    color: appColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: AppConstants.spacingLarge.h),
                SizedBox(
                  width: double.infinity,
                  child: SubmitButton(
                    text: 'Fund Goals',
                    loadingText: 'Allocating Savings...',
                    isLoading: goalsViewModel.isFundingGoals,
                    icon: Icons.trending_up_rounded,
                    color: appColors.success,
                    foregroundColor: appColors.onSuccess,
                    borderRadius: AppConstants.borderRadiusLarge,
                    height: AppConstants.componentHeightLarge,
                    onPressed: () =>
                        _showCustomFundingDialog(context, goalsViewModel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationsSection(
      BuildContext context, GoalsViewModel goalsViewModel) {
    final recommendations = goalsViewModel.goalRecommendations;
    if (recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    final currency = di.sl<SettingsService>().currency;
    final appColors = context.appColors;

    return Padding(
      padding: AppConstants.screenPaddingHorizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recommended For You',
            style: TextStyle(
              fontSize: AppConstants.textSizeXLarge.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          ...recommendations.map((recommendation) {
            final deadline =
                DateTime.now().add(recommendation.suggestedDuration);
            final months =
                (recommendation.suggestedDuration.inDays / 30).round();
            return CustomCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: AppConstants.containerPaddingMedium,
                        decoration: BoxDecoration(
                          color: recommendation.icon.color
                              .withValues(alpha: AppConstants.opacityOverlay),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          recommendation.icon.icon,
                          color: recommendation.icon.color,
                          size: AppConstants.iconSizeLarge.sp,
                        ),
                      ),
                      SizedBox(width: AppConstants.spacingMedium.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              recommendation.title,
                              style: TextStyle(
                                fontSize: AppConstants.textSizeLarge.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: AppConstants.spacingXSmall.h),
                            Text(
                              recommendation.description,
                              style: TextStyle(
                                fontSize: AppConstants.textSizeSmall.sp,
                                color: appColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppConstants.spacingMedium.h),
                  Wrap(
                    spacing: AppConstants.spacingSmall.w,
                    runSpacing: AppConstants.spacingSmall.h,
                    children: [
                      Chip(
                        label: Text(
                          'Target: ${CurrencyFormatter.formatAmount(recommendation.suggestedAmount, currency)}',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeXSmall.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(
                          'Timeline: ${months <= 1 ? '1 month' : '$months months'}',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeXSmall.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(
                          'Suggested deadline: ${DateFormat('MMM yyyy').format(deadline)}',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeXSmall.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppConstants.spacingMedium.h),
                  Row(
                    children: [
                      Expanded(
                        child: SubmitButton.outlined(
                          text: 'Why this suggestion?',
                          height: AppConstants.componentHeightStandard,
                          borderRadius: AppConstants.borderRadiusMedium,
                          onPressed: () => _showRecommendationDetails(
                            context,
                            recommendation,
                          ),
                        ),
                      ),
                      SizedBox(width: AppConstants.spacingSmall.w),
                      Expanded(
                        child: SubmitButton(
                          text: 'Use Template',
                          isLoading: false,
                          height: AppConstants.componentHeightStandard,
                          borderRadius: AppConstants.borderRadiusMedium,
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
      ),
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
        if (!mounted) {
          return;
        }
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
      BuildContext context, GoalsViewModel goalsViewModel) {
    return Padding(
      padding: AppConstants.screenPaddingHorizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Goals',
            style: TextStyle(
              fontSize: AppConstants.textSizeXLarge.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          ...goalsViewModel.goals.map((goal) {
            return Padding(
              padding: AppConstants.cardMarginStandard,
              child: GoalCard(
                goal: goal,
                onTap: () => _showGoalDetails(context, goal),
                onEdit: () => _showEditGoalDialog(goal),
                onDelete: () => _showDeleteConfirmation(goal),
                onComplete: () => _showCompleteConfirmation(goal),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAddGoalSection() {
    return Padding(
      padding: AppConstants.screenPaddingHorizontal,
      child: Column(
        children: [
          SizedBox(height: AppConstants.spacingMedium.h),
          SubmitButton(
            text: 'Add New Goal',
            isLoading: false,
            icon: Icons.add_circle,
            color: Theme.of(context).colorScheme.primary,
            height: 50,
            onPressed: _showAddGoalDialog,
          ),
          SizedBox(height: AppConstants.spacingXXLarge.h),
        ],
      ),
    );
  }

  Future<void> _handleAllocateSavings(GoalsViewModel goalsVM) async {
    if (!mounted || goalsVM.isFundingGoals) {
      return;
    }

    if (goalsVM.availableSavings <= 0) {
      DialogUtils.showInfoDialog(
        context,
        title: 'No Savings Available',
        message:
            'There are no surplus savings to allocate right now. Try refreshing after tracking new expenses or closing the month.',
      );
      return;
    }

    final distribution = await goalsVM.previewFundingDistribution();
    if (!mounted) {
      return;
    }

    if (distribution.isEmpty) {
      DialogUtils.showInfoDialog(
        context,
        title: 'Allocation Not Required',
        message:
            'Great news! Your active goals are already fully funded with the current savings.',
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
        if (!mounted) {
          return;
        }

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
    final TextEditingController amountController = TextEditingController();
    final double maxAmount = goalsViewModel.availableSavings;
    final appColors = context.appColors;

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge.r),
        ),
        child: Padding(
          padding: AppConstants.containerPaddingLarge,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_rounded,
                    color: appColors.success,
                    size: AppConstants.iconSizeLarge.sp,
                  ),
                  SizedBox(width: AppConstants.spacingMedium.w),
                  Expanded(
                    child: Text(
                      'Fund Your Goals',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeXLarge.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppConstants.spacingXLarge.h),
              Container(
                padding: AppConstants.containerPaddingMedium,
                decoration: BoxDecoration(
                  color: appColors.success
                      .withValues(alpha: AppConstants.opacityOverlay),
                  borderRadius:
                      BorderRadius.circular(AppConstants.borderRadiusMedium.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Available:',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeMedium.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatAmount(maxAmount, 'MYR'),
                      style: TextStyle(
                        fontSize: AppConstants.textSizeLarge.sp,
                        fontWeight: FontWeight.bold,
                        color: appColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppConstants.spacingLarge.h),
              CustomTextField.currency(
                controller: amountController,
                labelText: 'Amount to Allocate',
                hintText: 'Enter amount to distribute to goals',
                currencySymbol: 'MYR',
                isRequired: true,
              ),
              SizedBox(height: AppConstants.spacingMedium.h),
              Row(
                children: [
                  _buildQuickAmountButton(
                      amountController, maxAmount * 0.25, '25%'),
                  SizedBox(width: AppConstants.spacingSmall.w),
                  _buildQuickAmountButton(
                      amountController, maxAmount * 0.5, '50%'),
                  SizedBox(width: AppConstants.spacingSmall.w),
                  _buildQuickAmountButton(
                      amountController, maxAmount * 0.75, '75%'),
                  SizedBox(width: AppConstants.spacingSmall.w),
                  _buildQuickAmountButton(amountController, maxAmount, 'All'),
                ],
              ),
              SizedBox(height: AppConstants.spacingLarge.h),
              Text(
                'Amount will be distributed among your goals based on their priority and urgency.',
                style: TextStyle(
                  fontSize: AppConstants.textSizeSmall.sp,
                  color: appColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppConstants.spacingXLarge.h),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(
                        AppConstants.cancelButtonText,
                        style:
                            TextStyle(fontSize: AppConstants.textSizeMedium.sp),
                      ),
                    ),
                  ),
                  SizedBox(width: AppConstants.spacingMedium.w),
                  Expanded(
                    flex: 2,
                    child: SubmitButton(
                      text: 'Preview Distribution',
                      isLoading: false,
                      color: appColors.success,
                      foregroundColor: appColors.onSuccess,
                      borderRadius: AppConstants.borderRadiusLarge,
                      height: AppConstants.componentHeightStandard,
                      onPressed: () {
                        final amount = double.tryParse(amountController.text);
                        if (amount != null &&
                            amount > 0 &&
                            amount <= maxAmount) {
                          Navigator.pop(dialogContext);
                          _allocateCustomAmount(
                              context, goalsViewModel, amount);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAmountButton(
      TextEditingController controller, double amount, String label) {
    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          controller.text = amount.toStringAsFixed(2);
        },
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.symmetric(vertical: AppConstants.spacingSmall.h),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(AppConstants.borderRadiusMedium.r),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: AppConstants.textSizeSmall.sp),
        ),
      ),
    );
  }

  Future<void> _allocateCustomAmount(BuildContext context,
      GoalsViewModel goalsViewModel, double amount) async {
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

    if (!mounted || !ctx.mounted) return;
    showFundingPreviewDialog(
      context: ctx,
      availableSavings: amount,
      distribution: distribution,
      goals: goalsViewModel.goals,
      onConfirm: () async {
        final success =
            await goalsViewModel.allocateCustomSavingsToGoals(amount);
        if (!mounted || !ctx.mounted) return;
        _showFundingResult(ctx, success, amount, goalsViewModel.errorMessage);
      },
    );
  }

  void _showFundingResult(
      BuildContext context, bool success, double amount, String? errorMessage) {
    final ctx = context;
    if (!mounted || !ctx.mounted) return;
    if (success) {
      SnackbarUtils.showSuccess(
        ctx,
        'Successfully allocated ${CurrencyFormatter.formatAmount(amount, 'MYR')} to your goals!',
      );
    } else {
      SnackbarUtils.showError(
        ctx,
        errorMessage ?? 'Failed to allocate savings',
      );
    }
  }

  void _showGoalDetails(BuildContext context, FinancialGoal goal) {
    DialogUtils.showInfoDialog(
      context,
      title: goal.title,
      message:
          'Target: ${CurrencyFormatter.formatAmount(goal.targetAmount, 'MYR')}\n'
          'Current: ${CurrencyFormatter.formatAmount(goal.currentAmount, 'MYR')}\n'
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
      content:
          'Are you sure you want to delete "${goal.title}"? This action cannot be undone.',
    );
    if (confirmed && mounted) {
      await _goalsViewModel.deleteGoal(goal.id);
    }
  }

  Future<void> _showCompleteConfirmation(FinancialGoal goal) async {
    final confirmed = await DialogUtils.showConfirmationDialog(
      context,
      title: 'Complete Goal',
      content:
          'Mark "${goal.title}" as completed? It will be moved to your goal history.',
      confirmText: 'Complete',
      confirmColor: context.appColors.success,
      icon: Icons.check_circle_outline,
    );
    if (confirmed == true && mounted) {
      await _goalsViewModel.completeGoal(goal.id);
    }
  }
}
