import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/category_manager.dart';
import '../viewmodels/expenses_viewmodel.dart';
import 'custom_card.dart';
import 'state_placeholder.dart';

class CategoryDistributionCard extends StatelessWidget {
  final DateTime selectedDate;

  const CategoryDistributionCard({
    super.key,
    required this.selectedDate,
  });

  @override
  Widget build(BuildContext context) {
    final expensesViewModel = Provider.of<ExpensesViewModel>(context);
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return CustomCard.withTitle(
      title: AppConstants.categoryDistributionTitle,
      icon: Icons.pie_chart,
      trailing: Text(
        '${selectedDate.year}-${selectedDate.month}',
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: AppConstants.textSizeSmall.sp,
          color: appColors.textSecondary,
        ),
      ),
      child: FutureBuilder<Map<String, double>>(
        future: expensesViewModel.getCategoryTotals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return SizedBox(
              height: 400.h,
              child: const Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return SizedBox(
              height: 400.h,
              child: ErrorStateWidget(
                title: 'Error loading category data',
                message: '${snapshot.error}',
              ),
            );
          }

          final categoryTotals = snapshot.data ?? {};

          if (categoryTotals.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.pie_chart_outline,
              title: 'No expense data for this period',
              subtitle: 'Try selecting a different month or adding expenses',
              compact: true,
            );
          }

          final totalAmount =
              categoryTotals.values.fold<double>(0, (sum, value) => sum + value);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 280.h,
                alignment: Alignment.center,
                child: _buildCustomPieChart(categoryTotals),
              ),
              SizedBox(height: AppConstants.spacingXXLarge.h),
              Center(
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Total Spent : ',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          color: colorScheme.onSurface,
                          fontSize: AppConstants.textSizeLarge.sp,
                        ),
                      ),
                      TextSpan(
                        text:
                            '${expensesViewModel.currentCurrency} ${totalAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: AppConstants.textSizeXLarge.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: AppConstants.spacingXXLarge.h),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: AppConstants.spacingLarge.w,
                  runSpacing: AppConstants.spacingMedium.h,
                  alignment: WrapAlignment.center,
                  children: categoryTotals.entries.map((entry) {
                    final categoryId = entry.key;
                    final percentage =
                        (entry.value / totalAmount * 100).toStringAsFixed(1);
                    return Container(
                      margin:
                          EdgeInsets.only(bottom: AppConstants.spacingXSmall.h),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 12.w,
                            height: 12.h,
                            decoration: BoxDecoration(
                              color: CategoryManager.getColorFromId(categoryId),
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: AppConstants.spacingXSmall.w),
                          Text(
                            '${CategoryManager.getNameFromId(categoryId)} ($percentage%)',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: AppConstants.textSizeSmall.sp,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCustomPieChart(Map<String, double> categoryTotals) {
    final sections = <PieChartSectionData>[];
    final totalAmount =
        categoryTotals.values.fold<double>(0, (sum, value) => sum + value);

    for (final entry in categoryTotals.entries) {
      final categoryId = entry.key;
      final amount = entry.value;
      final percentage = amount / totalAmount;

      sections.add(
        PieChartSectionData(
          color: CategoryManager.getColorFromId(categoryId),
          value: amount,
          title: '${(percentage * 100).toStringAsFixed(0)}%',
          radius: 115.r,
          titleStyle: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: AppConstants.textSizeSmall.sp,
            fontWeight: FontWeight.bold,
          ),
          badgeWidget: _Badge(
            CategoryManager.getIconFromId(categoryId),
            size: AppConstants.iconSizeMedium.sp,
            borderColor: CategoryManager.getColorFromId(categoryId),
          ),
          badgePositionPercentageOffset: 0.9,
          showTitle: percentage > 0.05,
        ),
      );
    }

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 0,
        sectionsSpace: 2,
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {},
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
    final appColors = context.appColors;

    return AnimatedContainer(
      duration: AppConstants.animationDurationShort,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        shape: BoxShape.circle,
        border: Border.all(
          color:
              appColors.shadow.withAlpha((255 * AppConstants.opacityLow).toInt()),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow
                .withAlpha((255 * AppConstants.opacityLow).toInt()),
            blurRadius: AppConstants.elevationSmall * 2,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: EdgeInsets.all(AppConstants.spacingXXSmall.w),
      child: Icon(icon, size: size, color: borderColor),
    );
  }
}
