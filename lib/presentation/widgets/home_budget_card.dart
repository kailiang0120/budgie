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

/// Compact budget card widget designed for home screen.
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
      vertical: AppConstants.spacingMedium.h,
    );

    if (isLoading) {
      return _buildLoadingCard(context, cardMargin);
    }

    return CustomCard(
      margin: cardMargin,
      onTap: onTap,
      showSplash: false,
      child: budget == null
          ? _buildNoBudgetState(context)
          : _buildBudgetContent(context),
    );
  }

  Widget _buildLoadingCard(BuildContext context, EdgeInsetsGeometry margin) {
    final skeletonColor = context.appColors.skeletonBase;

    return CustomCard(
      margin: margin,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48.w,
                height: 48.h,
                decoration: BoxDecoration(
                  color: skeletonColor,
                  borderRadius:
                      BorderRadius.circular(AppConstants.borderRadiusMedium.r),
                ),
              ),
              SizedBox(width: AppConstants.spacingMedium.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16.h,
                      width: 100.w,
                      decoration: BoxDecoration(
                        color: skeletonColor,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingSmall.h),
                    Container(
                      height: 20.h,
                      width: 150.w,
                      decoration: BoxDecoration(
                        color: skeletonColor,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoBudgetState(BuildContext context) {
    final monthName = DateFormat('MMMM yyyy').format(selectedDate);
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: AppConstants.containerPaddingMedium,
              decoration: BoxDecoration(
                color: colorScheme.primary
                    .withAlpha((255 * AppConstants.opacityOverlay).toInt()),
                borderRadius:
                    BorderRadius.circular(AppConstants.borderRadiusMedium.r),
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: AppConstants.iconSizeLarge.sp,
                color: colorScheme.primary,
              ),
            ),
            SizedBox(width: AppConstants.spacingMedium.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budget - $monthName',
                    style: TextStyle(
                      fontSize: AppConstants.textSizeSmall.sp,
                      color: appColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingXSmall.h),
                  Text(
                    'No Budget Set',
                    style: TextStyle(
                      fontSize: AppConstants.textSizeLarge.sp,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(
              label: AppConstants.setBudgetTitle,
              color: colorScheme.onPrimary,
              backgroundColor: colorScheme.primary,
            ),
          ],
        ),
        SizedBox(height: AppConstants.spacingMedium.h),
        Text(
          'Tap to set your budget for $monthName',
          style: TextStyle(
            fontSize: AppConstants.textSizeSmall.sp,
            color: appColors.textMuted,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetContent(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final monthName = DateFormat('MMMM yyyy').format(selectedDate);
    final remaining = budget!.left;
    final percentage = budget!.total > 0 ? (remaining / budget!.total) : 0.0;
    final isLow = percentage < 0.3 && percentage > 0;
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
      children: [
        Row(
          children: [
            Container(
              padding: AppConstants.containerPaddingMedium,
              decoration: BoxDecoration(
                color: colorScheme.primary
                    .withAlpha((255 * AppConstants.opacityOverlay).toInt()),
                borderRadius:
                    BorderRadius.circular(AppConstants.borderRadiusMedium.r),
              ),
              child: Icon(
                Icons.account_balance_wallet,
                size: AppConstants.iconSizeLarge.sp,
                color: colorScheme.primary,
              ),
            ),
            SizedBox(width: AppConstants.spacingMedium.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budget - $monthName',
                    style: TextStyle(
                      fontSize: AppConstants.textSizeSmall.sp,
                      color: appColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingXSmall.h),
                  Text(
                    CurrencyFormatter.formatAmount(
                        budget!.total, budget!.currency),
                    style: TextStyle(
                      fontSize: AppConstants.textSizeLarge.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(
              label: statusText,
              color: statusColor,
            ),
          ],
        ),
        SizedBox(height: AppConstants.spacingLarge.h),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Remaining',
                        style: TextStyle(
                          fontSize: AppConstants.textSizeSmall.sp,
                          color: appColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Used ${((1 - percentage) * 100).clamp(0, 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: AppConstants.textSizeSmall.sp,
                          color: appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppConstants.spacingSmall.h),
                  Text(
                    CurrencyFormatter.formatAmount(remaining, budget!.currency),
                    style: TextStyle(
                      fontSize: AppConstants.textSizeXLarge.sp,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingMedium.h),
                  AppProgressBar(
                    value: percentage.clamp(0, 1).toDouble(),
                    color: statusColor,
                    height: 6.0,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
