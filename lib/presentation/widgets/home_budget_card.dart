import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/budget.dart';
import '../shared/models/date_filter_mode.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'app_progress_bar.dart';
import 'custom_card.dart';
import 'status_badge.dart';

/// Hero fintech budget summary card for the home screen.
class HomeBudgetCard extends StatelessWidget {
  final Budget? budget;
  final DateTime selectedDate;
  final DateFilterMode filterMode;
  final VoidCallback onTap;
  final bool isLoading;

  const HomeBudgetCard({
    super.key,
    required this.budget,
    required this.selectedDate,
    required this.filterMode,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final cardMargin = EdgeInsets.symmetric(
      horizontal: AppConstants.spacingLarge.w,
      vertical: AppConstants.spacingSmall.h,
    );

    if (isLoading) {
      return _buildLoadingCard(context, cardMargin);
    }

    return CustomCard(
      margin: cardMargin,
      padding: EdgeInsets.all(18.w),
      onTap: onTap,
      child: budget == null
          ? _buildNoBudgetState(context)
          : _buildBudgetContent(context),
    );
  }

  Widget _buildLoadingCard(BuildContext context, EdgeInsetsGeometry margin) {
    final skeletonColor = context.appColors.skeletonBase;

    return CustomCard(
      margin: margin,
      padding: EdgeInsets.all(18.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 14.h,
                width: 110.w,
                decoration: BoxDecoration(
                  color: skeletonColor,
                  borderRadius: BorderRadius.circular(6.r),
                ),
              ),
              Container(
                height: 22.h,
                width: 72.w,
                decoration: BoxDecoration(
                  color: skeletonColor,
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Container(
            height: 30.h,
            width: 170.w,
            decoration: BoxDecoration(
              color: skeletonColor,
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
          SizedBox(height: 14.h),
          Container(
            height: 6.h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: skeletonColor,
              borderRadius: BorderRadius.circular(999.r),
            ),
          ),
          SizedBox(height: 14.h),
          Container(
            height: 44.h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: skeletonColor,
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoBudgetState(BuildContext context) {
    final monthName = DateFormat('MMMM yyyy').format(selectedDate);
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return Row(
      children: [
        Container(
          width: 44.r,
          height: 44.r,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: Icon(
            Icons.account_balance_wallet_outlined,
            size: 22.sp,
            color: colorScheme.primary,
          ),
        ),
        SizedBox(width: 14.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                monthName,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: appColors.textSecondary,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                'No Budget Set',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                'Tap to set monthly limit',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12.sp,
                  color: appColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 8.w),
        StatusBadge(
          label: AppConstants.setBudgetTitle,
          color: colorScheme.onPrimary,
          backgroundColor: colorScheme.primary,
        ),
      ],
    );
  }

  Widget _buildBudgetContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final monthName = DateFormat('MMMM yyyy').format(selectedDate);
    final total = budget!.total;
    final remaining = budget!.left;
    final spent = (total - remaining).clamp(0.0, double.infinity);
    final remainingRatio = total > 0 ? (remaining / total) : 0.0;
    final usedRatio = total > 0 ? (spent / total) : 0.0;
    final isLow = remainingRatio < 0.3 && remainingRatio > 0;
    final isNegative = remaining <= 0;

    final statusColor = isNegative
        ? colorScheme.error
        : isLow
            ? appColors.warning
            : appColors.success;

    final statusText = isNegative
        ? 'Overspent'
        : isLow
            ? 'Low Budget'
            : 'On Track';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Remaining · $monthName',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w500,
                  color: appColors.textSecondary,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            StatusBadge(
              label: statusText,
              color: statusColor,
              compact: true,
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  CurrencyFormatter.formatAmount(remaining, budget!.currency),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    fontFeatures: AppTheme.tabularFigures,
                    color: isNegative ? colorScheme.error : colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Text(
              '${(usedRatio * 100).clamp(0, 999).toStringAsFixed(0)}% used',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                fontFeatures: AppTheme.tabularFigures,
                color: statusColor,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        AppProgressBar(
          value: remainingRatio.clamp(0.0, 1.0),
          color: statusColor,
          height: 6.5,
        ),
        SizedBox(height: 14.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest
                .withValues(alpha: theme.brightness == Brightness.dark ? 0.35 : 0.5),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            children: [
              Expanded(
                child: _MetricItem(
                  label: 'Spent',
                  value: CurrencyFormatter.formatAmount(spent, budget!.currency),
                  valueColor: colorScheme.onSurface,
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
                  child: _MetricItem(
                    label: 'Total Budget',
                    value:
                        CurrencyFormatter.formatAmount(total, budget!.currency),
                    valueColor: colorScheme.onSurface,
                    labelColor: appColors.textSecondary,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18.sp,
                color: appColors.textMuted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;

  const _MetricItem({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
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
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              fontFeatures: AppTheme.tabularFigures,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
