import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../shared/models/date_filter_mode.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/category_manager.dart';
import '../utils/snackbar_utils.dart';
import '../viewmodels/expenses_viewmodel.dart';
import 'app_progress_bar.dart';
import 'custom_card.dart';
import 'state_placeholder.dart';

class SpendingTrendsCard extends StatelessWidget {
  final DateTime selectedDate;
  final DateFilterMode? filterMode;

  const SpendingTrendsCard({
    super.key,
    required this.selectedDate,
    this.filterMode,
  });

  @override
  Widget build(BuildContext context) {
    final expensesViewModel = Provider.of<ExpensesViewModel>(context);
    final hasExpenses = expensesViewModel.filteredExpenses.isNotEmpty;
    final appColors = context.appColors;

    return CustomCard.withTitle(
      title: AppConstants.spendingTrendsTitle,
      icon: Icons.trending_up,
      trailing: Text(
        _getDateDisplayText(),
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: AppConstants.textSizeSmall.sp,
          color: appColors.textSecondary,
        ),
      ),
      child: !hasExpenses
          ? const EmptyStateWidget(
              icon: Icons.show_chart,
              title: 'No trend data available',
              subtitle: 'Add more expenses to see spending patterns',
              compact: true,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopCategoriesChart(expensesViewModel),
                SizedBox(height: AppConstants.spacingLarge.h),
                _buildSpendingPattern(context, expensesViewModel),
              ],
            ),
    );
  }

  String _getDateDisplayText() {
    switch (filterMode) {
      case DateFilterMode.day:
        return '${selectedDate.year}-${selectedDate.month}-${selectedDate.day}';
      case DateFilterMode.year:
        return '${selectedDate.year}';
      case DateFilterMode.month:
      default:
        return '${selectedDate.year}-${selectedDate.month}';
    }
  }

  Widget _buildTopCategoriesChart(ExpensesViewModel viewModel) {
    return FutureBuilder<Map<String, double>>(
      future: viewModel.getCategoryTotals(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 120.h,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final categoryTotals = snapshot.data ?? {};

        if (categoryTotals.isEmpty) {
          return SizedBox(
            height: 120.h,
            child: const EmptyStateWidget(
              icon: Icons.category_outlined,
              title: 'No category data for this period',
              compact: true,
            ),
          );
        }

        final sortedCategories = categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final topCategories = sortedCategories.take(5).toList();
        final highestAmount = topCategories.first.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.topCategoriesTitle,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: AppConstants.textSizeLarge.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: AppConstants.spacingMedium.h),
            ...topCategories.map((entry) {
              final percentage =
                  highestAmount > 0 ? entry.value / highestAmount : 0.0;
              final category = entry.key;

              return Padding(
                padding: EdgeInsets.only(bottom: AppConstants.spacingMedium.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          CategoryManager.getIcon(category),
                          size: AppConstants.iconSizeSmall.sp,
                          color: CategoryManager.getColor(category),
                        ),
                        SizedBox(width: AppConstants.spacingSmall.w),
                        Text(
                          CategoryManager.getName(category),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: AppConstants.textSizeMedium.sp,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${viewModel.currentCurrency} ${entry.value.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontWeight: FontWeight.w600,
                            fontSize: AppConstants.textSizeMedium.sp,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppConstants.spacingXSmall.h),
                    AppProgressBar(
                      value: percentage,
                      color: CategoryManager.getColor(category),
                      height: 12.0,
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildSpendingPattern(
      BuildContext context, ExpensesViewModel viewModel) {
    switch (filterMode) {
      case DateFilterMode.year:
        return _buildYearlySpendingPattern(context, viewModel);
      case DateFilterMode.day:
      case DateFilterMode.month:
      default:
        return _buildDailySpendingPattern(context, viewModel);
    }
  }

  Widget _buildDailySpendingPattern(
      BuildContext context, ExpensesViewModel viewModel) {
    return FutureBuilder<Map<int, double>>(
      future: viewModel.calculateDailySpendingPattern(selectedDate),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 150.h,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return SizedBox(
            height: 150.h,
            child: ErrorStateWidget(
              title: 'Unable to load daily pattern',
              message: '${snapshot.error}',
            ),
          );
        }

        final dailyTotals = snapshot.data ?? {};

        if (dailyTotals.isEmpty ||
            dailyTotals.values.every((amount) => amount == 0.0)) {
          return SizedBox(
            height: 150.h,
            child: const EmptyStateWidget(
              icon: Icons.calendar_today_outlined,
              title: 'No daily data for this period',
              compact: true,
            ),
          );
        }

        final highestAmount =
            dailyTotals.values.where((amount) => amount > 0).isNotEmpty
                ? dailyTotals.values.reduce((a, b) => a > b ? a : b)
                : 1.0;

        final daysInMonth =
            DateTime(selectedDate.year, selectedDate.month + 1, 0).day;
        final colorScheme = Theme.of(context).colorScheme;
        final appColors = context.appColors;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.dailySpendingTitle,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: AppConstants.textSizeLarge.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: AppConstants.spacingMedium.h),
            SizedBox(
              height: 150.h,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(daysInMonth, (index) {
                  final day = index + 1;
                  final amount = dailyTotals[day] ?? 0.0;
                  final barHeight =
                      amount > 0 ? (amount / highestAmount) * 120.h : 0.0;
                  final isToday = day == DateTime.now().day &&
                      selectedDate.year == DateTime.now().year &&
                      selectedDate.month == DateTime.now().month;

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingXXSmall.w),
                      child: GestureDetector(
                        onTap: amount > 0
                            ? () {
                                SnackbarUtils.showInfo(
                                  context,
                                  'Day $day: ${viewModel.currentCurrency} ${amount.toStringAsFixed(2)}',
                                );
                              }
                            : null,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: AppConstants.animationDurationMedium,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: amount > 0
                                    ? colorScheme.primary.withAlpha(
                                        (255 * AppConstants.opacityHigh)
                                            .toInt())
                                    : colorScheme.primary.withAlpha(
                                        (255 * AppConstants.opacityOverlay)
                                            .toInt()),
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(
                                      AppConstants.borderRadiusSmall.r),
                                ),
                              ),
                            ),
                            SizedBox(height: AppConstants.spacingXXSmall.h),
                            Text(
                              day.toString(),
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: AppConstants.textSizeXXSmall.sp,
                                fontWeight: isToday
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: isToday
                                    ? colorScheme.primary
                                    : appColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildYearlySpendingPattern(
      BuildContext context, ExpensesViewModel viewModel) {
    return FutureBuilder<Map<int, double>>(
      future: viewModel.calculateYearlySpendingPattern(selectedDate.year),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 150.h,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return SizedBox(
            height: 150.h,
            child: ErrorStateWidget(
              title: 'Unable to load yearly pattern',
              message: '${snapshot.error}',
            ),
          );
        }

        final monthlyTotals = snapshot.data ?? {};

        if (monthlyTotals.isEmpty ||
            monthlyTotals.values.every((amount) => amount == 0.0)) {
          return SizedBox(
            height: 150.h,
            child: const EmptyStateWidget(
              icon: Icons.date_range,
              title: 'No yearly data for this period',
              compact: true,
            ),
          );
        }

        final highestAmount =
            monthlyTotals.values.where((amount) => amount > 0).isNotEmpty
                ? monthlyTotals.values.reduce((a, b) => a > b ? a : b)
                : 1.0;

        const monthNames = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec'
        ];
        final colorScheme = Theme.of(context).colorScheme;
        final appColors = context.appColors;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly Spending Pattern',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: AppConstants.textSizeLarge.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: AppConstants.spacingMedium.h),
            SizedBox(
              height: 150.h,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(12, (index) {
                  final month = index + 1;
                  final amount = monthlyTotals[month] ?? 0.0;
                  final barHeight =
                      amount > 0 ? (amount / highestAmount) * 120.h : 0.0;
                  final isCurrentMonth = month == DateTime.now().month &&
                      selectedDate.year == DateTime.now().year;

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingXXSmall.w),
                      child: GestureDetector(
                        onTap: amount > 0
                            ? () {
                                SnackbarUtils.showInfo(
                                  context,
                                  '${monthNames[index]}: ${viewModel.currentCurrency} ${amount.toStringAsFixed(2)}',
                                );
                              }
                            : null,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: AppConstants.animationDurationMedium,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: amount > 0
                                    ? colorScheme.primary.withAlpha(
                                        (255 * AppConstants.opacityHigh)
                                            .toInt())
                                    : colorScheme.primary.withAlpha(
                                        (255 * AppConstants.opacityOverlay)
                                            .toInt()),
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(
                                      AppConstants.borderRadiusSmall.r),
                                ),
                              ),
                            ),
                            SizedBox(height: AppConstants.spacingXXSmall.h),
                            Text(
                              monthNames[index],
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: AppConstants.textSizeXXSmall.sp,
                                fontWeight: isCurrentMonth
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: isCurrentMonth
                                    ? colorScheme.primary
                                    : appColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}
