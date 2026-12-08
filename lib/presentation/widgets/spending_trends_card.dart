import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../shared/models/date_filter_mode.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/category_manager.dart';
import '../utils/currency_formatter.dart';
import '../viewmodels/expenses_viewmodel.dart';
import 'app_progress_bar.dart';
import 'custom_card.dart';
import 'state_placeholder.dart';
import 'status_badge.dart';

class SpendingTrendsCard extends StatefulWidget {
  final DateTime selectedDate;
  final DateFilterMode? filterMode;

  const SpendingTrendsCard({
    super.key,
    required this.selectedDate,
    this.filterMode,
  });

  @override
  State<SpendingTrendsCard> createState() => _SpendingTrendsCardState();
}

class _SpendingTrendsCardState extends State<SpendingTrendsCard> {
  int? _selectedBucket;

  @override
  void didUpdateWidget(covariant SpendingTrendsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate ||
        oldWidget.filterMode != widget.filterMode) {
      _selectedBucket = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expensesViewModel = Provider.of<ExpensesViewModel>(context);
    final hasExpenses = expensesViewModel.filteredExpenses.isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return CustomCard.withTitle(
      title: AppConstants.spendingTrendsTitle,
      icon: Icons.trending_up_rounded,
      margin: EdgeInsets.zero,
      trailing: StatusBadge(
        label: _getDateDisplayText(),
        color: appColors.textSecondary,
        backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderColor: appColors.borderSubtle,
        compact: true,
      ),
      child: !hasExpenses
          ? const EmptyStateWidget(
              icon: Icons.show_chart_rounded,
              title: 'No trend data',
              subtitle: 'Add expenses to view trends.',
              compact: true,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopCategoriesChart(context, expensesViewModel),
                SizedBox(height: 18.h),
                Divider(height: 1, color: appColors.borderSubtle),
                SizedBox(height: 16.h),
                _buildSpendingPattern(context, expensesViewModel),
              ],
            ),
    );
  }

  String _getDateDisplayText() {
    final m = widget.selectedDate.month.toString().padLeft(2, '0');
    final d = widget.selectedDate.day.toString().padLeft(2, '0');
    switch (widget.filterMode) {
      case DateFilterMode.day:
        return '${widget.selectedDate.year}-$m-$d';
      case DateFilterMode.year:
        return '${widget.selectedDate.year}';
      case DateFilterMode.month:
      default:
        return '${widget.selectedDate.year}-$m';
    }
  }

  Widget _buildTopCategoriesChart(
      BuildContext context, ExpensesViewModel viewModel) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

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
              title: 'No category data',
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
                fontSize: 14.5.sp,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 12.h),
            ...topCategories.map((entry) {
              final ratio =
                  highestAmount > 0 ? entry.value / highestAmount : 0.0;
              final category = entry.key;
              final catColor = CategoryManager.getColor(category);

              return Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24.r,
                          height: 24.r,
                          decoration: BoxDecoration(
                            color: catColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(7.r),
                          ),
                          child: Icon(
                            CategoryManager.getIcon(category),
                            size: 13.sp,
                            color: catColor,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            CategoryManager.getName(category),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatAmount(
                            entry.value,
                            viewModel.currentCurrency,
                          ),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5.sp,
                            fontFeatures: AppTheme.tabularFigures,
                            color: appColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    AppProgressBar(
                      value: ratio,
                      color: catColor,
                      height: 6.0,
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
    switch (widget.filterMode) {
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
      future: viewModel.calculateDailySpendingPattern(widget.selectedDate),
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
            height: 140.h,
            child: const EmptyStateWidget(
              icon: Icons.calendar_today_outlined,
              title: 'No daily data',
              compact: true,
            ),
          );
        }

        final highestAmount =
            dailyTotals.values.where((amount) => amount > 0).isNotEmpty
                ? dailyTotals.values.reduce((a, b) => a > b ? a : b)
                : 1.0;

        final daysInMonth =
            DateTime(widget.selectedDate.year, widget.selectedDate.month + 1, 0)
                .day;
        final colorScheme = Theme.of(context).colorScheme;
        final appColors = context.appColors;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    AppConstants.dailySpendingTitle,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                if (_selectedBucket != null &&
                    (dailyTotals[_selectedBucket] ?? 0) > 0) ...[
                  SizedBox(width: 8.w),
                  StatusBadge(
                    label:
                        'Day $_selectedBucket · ${CurrencyFormatter.formatAmount(dailyTotals[_selectedBucket]!, viewModel.currentCurrency)}',
                    color: colorScheme.primary,
                    compact: true,
                  ),
                ],
              ],
            ),
            SizedBox(height: 14.h),
            SizedBox(
              height: 146.h,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(daysInMonth, (index) {
                  final day = index + 1;
                  final amount = dailyTotals[day] ?? 0.0;
                  final barHeight =
                      amount > 0 ? ((amount / highestAmount) * 112.h).clamp(6.h, 112.h) : 4.h;
                  final isSelected = _selectedBucket == day;
                  final showTick = day == 1 ||
                      day % 5 == 0 ||
                      day == daysInMonth;
                  final isToday = day == DateTime.now().day &&
                      widget.selectedDate.year == DateTime.now().year &&
                      widget.selectedDate.month == DateTime.now().month;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: amount > 0
                          ? () => setState(() {
                                _selectedBucket = isSelected ? null : day;
                              })
                          : null,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 1.w),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: AppConstants.animationDurationShort,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colorScheme.primary
                                    : amount > 0
                                        ? colorScheme.primary.withValues(
                                            alpha: isToday ? 0.85 : 0.45,
                                          )
                                        : appColors.progressTrack,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(4.r),
                                ),
                              ),
                            ),
                            SizedBox(height: 5.h),
                            SizedBox(
                              height: 14.h,
                              child: showTick
                                  ? Text(
                                      day.toString(),
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 9.5.sp,
                                        fontFeatures: AppTheme.tabularFigures,
                                        fontWeight: (isToday || isSelected)
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: (isToday || isSelected)
                                            ? colorScheme.primary
                                            : appColors.textMuted,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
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
      future: viewModel.calculateYearlySpendingPattern(widget.selectedDate.year),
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
            height: 140.h,
            child: const EmptyStateWidget(
              icon: Icons.date_range_rounded,
              title: 'No yearly data',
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
          'Dec',
        ];
        final colorScheme = Theme.of(context).colorScheme;
        final appColors = context.appColors;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Monthly Pattern',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                if (_selectedBucket != null &&
                    _selectedBucket! >= 1 &&
                    _selectedBucket! <= 12 &&
                    (monthlyTotals[_selectedBucket] ?? 0) > 0) ...[
                  SizedBox(width: 8.w),
                  StatusBadge(
                    label:
                        '${monthNames[_selectedBucket! - 1]} · ${CurrencyFormatter.formatAmount(monthlyTotals[_selectedBucket]!, viewModel.currentCurrency)}',
                    color: colorScheme.primary,
                    compact: true,
                  ),
                ],
              ],
            ),
            SizedBox(height: 14.h),
            SizedBox(
              height: 146.h,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(12, (index) {
                  final month = index + 1;
                  final amount = monthlyTotals[month] ?? 0.0;
                  final barHeight =
                      amount > 0 ? ((amount / highestAmount) * 112.h).clamp(6.h, 112.h) : 4.h;
                  final isSelected = _selectedBucket == month;
                  final isCurrentMonth = month == DateTime.now().month &&
                      widget.selectedDate.year == DateTime.now().year;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: amount > 0
                          ? () => setState(() {
                                _selectedBucket = isSelected ? null : month;
                              })
                          : null,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2.5.w),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: AppConstants.animationDurationShort,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colorScheme.primary
                                    : amount > 0
                                        ? colorScheme.primary.withValues(
                                            alpha: isCurrentMonth ? 0.85 : 0.45,
                                          )
                                        : appColors.progressTrack,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(6.r),
                                ),
                              ),
                            ),
                            SizedBox(height: 5.h),
                            Text(
                              monthNames[index],
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 9.5.sp,
                                fontWeight: (isCurrentMonth || isSelected)
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: (isCurrentMonth || isSelected)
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
