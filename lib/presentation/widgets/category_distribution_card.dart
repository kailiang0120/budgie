import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/category_manager.dart';
import '../utils/currency_formatter.dart';
import '../viewmodels/expenses_viewmodel.dart';
import 'custom_card.dart';
import 'state_placeholder.dart';
import 'status_badge.dart';

class CategoryDistributionCard extends StatefulWidget {
  final DateTime selectedDate;

  const CategoryDistributionCard({
    super.key,
    required this.selectedDate,
  });

  @override
  State<CategoryDistributionCard> createState() =>
      _CategoryDistributionCardState();
}

class _CategoryDistributionCardState extends State<CategoryDistributionCard> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final expensesViewModel = Provider.of<ExpensesViewModel>(context);
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final periodLabel =
        '${widget.selectedDate.year}-${widget.selectedDate.month.toString().padLeft(2, '0')}';

    return CustomCard.withTitle(
      title: AppConstants.categoryDistributionTitle,
      icon: Icons.pie_chart_outline_rounded,
      margin: EdgeInsets.zero,
      trailing: StatusBadge(
        label: periodLabel,
        color: appColors.textSecondary,
        backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderColor: appColors.borderSubtle,
        compact: true,
      ),
      child: FutureBuilder<Map<String, double>>(
        future: expensesViewModel.getCategoryTotals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return SizedBox(
              height: 240.h,
              child: const Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return SizedBox(
              height: 240.h,
              child: ErrorStateWidget(
                title: 'Error loading category data',
                message: '${snapshot.error}',
              ),
            );
          }

          final categoryTotals = snapshot.data ?? {};
          if (categoryTotals.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.pie_chart_outline_rounded,
              title: 'No expenses this period',
              subtitle: 'Add expenses or switch dates.',
              compact: true,
            );
          }

          final sortedEntries = categoryTotals.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final totalAmount =
              sortedEntries.fold<double>(0, (sum, entry) => sum + entry.value);
          final currency = expensesViewModel.currentCurrency;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 220.h,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _buildDonutChart(sortedEntries, totalAmount, theme: Theme.of(context)),
                    IgnorePointer(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _touchedIndex >= 0 &&
                                    _touchedIndex < sortedEntries.length
                                ? CategoryManager.getNameFromId(
                                    sortedEntries[_touchedIndex].key)
                                : 'Total Spent',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 11.5.sp,
                              color: appColors.textSecondary,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20.w),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                CurrencyFormatter.formatAmount(
                                  _touchedIndex >= 0 &&
                                          _touchedIndex < sortedEntries.length
                                      ? sortedEntries[_touchedIndex].value
                                      : totalAmount,
                                  currency,
                                ),
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 17.sp,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: AppTheme.tabularFigures,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              Divider(height: 1, color: appColors.borderSubtle),
              SizedBox(height: 12.h),
              ...sortedEntries.asMap().entries.map((indexed) {
                final idx = indexed.key;
                final entry = indexed.value;
                final categoryId = entry.key;
                final color = CategoryManager.getColorFromId(categoryId);
                final name = CategoryManager.getNameFromId(categoryId);
                final pct = totalAmount > 0 ? (entry.value / totalAmount * 100) : 0.0;
                final isHighlighted = _touchedIndex == idx;

                return Container(
                  margin: EdgeInsets.only(bottom: 8.h),
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: isHighlighted
                        ? color.withValues(alpha: 0.08)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10.r,
                        height: 10.r,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          name,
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
                        CurrencyFormatter.formatAmount(entry.value, currency),
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppTheme.tabularFigures,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      SizedBox(
                        width: 46.w,
                        child: Text(
                          '${pct.toStringAsFixed(1)}%',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            fontFeatures: AppTheme.tabularFigures,
                            color: appColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDonutChart(
    List<MapEntry<String, double>> entries,
    double totalAmount, {
    required ThemeData theme,
  }) {
    final sections = <PieChartSectionData>[];

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final categoryId = entry.key;
      final amount = entry.value;
      final isTouched = i == _touchedIndex;
      final color = CategoryManager.getColorFromId(categoryId);

      sections.add(
        PieChartSectionData(
          color: color,
          value: amount,
          radius: isTouched ? 44.r : 36.r,
          showTitle: false,
          badgeWidget: isTouched
              ? _Badge(
                  CategoryManager.getIconFromId(categoryId),
                  size: 16.sp,
                  borderColor: color,
                )
              : null,
          badgePositionPercentageOffset: 1.05,
        ),
      );
    }

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 56.r,
        sectionsSpace: 3,
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {
            setState(() {
              if (!event.isInterestedForInteractions ||
                  pieTouchResponse == null ||
                  pieTouchResponse.touchedSection == null) {
                _touchedIndex = -1;
                return;
              }
              _touchedIndex =
                  pieTouchResponse.touchedSection!.touchedSectionIndex;
            });
          },
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color borderColor;

  const _Badge(
    this.icon, {
    required this.size,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor,
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(5.r),
      child: Icon(icon, size: size, color: borderColor),
    );
  }
}
