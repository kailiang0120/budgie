import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/financial_goal.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'custom_card.dart';
import 'status_badge.dart';

/// A reusable card widget for displaying completed goal history.
class GoalHistoryCard extends StatelessWidget {
  final GoalHistory history;
  final VoidCallback? onTap;

  const GoalHistoryCard({
    super.key,
    required this.history,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final formattedTarget =
        CurrencyFormatter.formatAmount(history.targetAmount, 'MYR');
    final formattedFinal =
        CurrencyFormatter.formatAmount(history.finalAmount, 'MYR');
    final completedDate =
        DateFormat('d MMM yyyy').format(history.completedDate);

    return CustomCard(
      elevation: AppConstants.elevationSmall,
      margin: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: AppConstants.containerPaddingSmall,
                decoration: BoxDecoration(
                  color: history.icon.color
                      .withAlpha((255 * AppConstants.opacityOverlay).toInt()),
                  borderRadius:
                      BorderRadius.circular(AppConstants.borderRadiusSmall.r),
                ),
                child: Icon(
                  history.icon.icon,
                  color: history.icon.color,
                  size: AppConstants.iconSizeMedium.sp,
                ),
              ),
              SizedBox(width: AppConstants.spacingMedium.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      history.title,
                      style: TextStyle(
                        fontSize: AppConstants.textSizeLarge.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Completed on $completedDate',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeSmall.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: '${history.achievementPercentage}%',
                color: history.icon.color,
              ),
            ],
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeXSmall.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                    Text(
                      formattedTarget,
                      style: TextStyle(
                        fontSize: AppConstants.textSizeMedium.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Achieved',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeXSmall.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                    Text(
                      formattedFinal,
                      style: TextStyle(
                        fontSize: AppConstants.textSizeMedium.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time Taken',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeXSmall.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                    Text(
                      '${history.daysTaken} days',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeMedium.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (history.notes != null && history.notes!.isNotEmpty) ...[
            SizedBox(height: AppConstants.spacingMedium.h),
            Divider(height: 1.h),
            SizedBox(height: AppConstants.spacingMedium.h),
            Text(
              'Notes',
              style: TextStyle(
                fontSize: AppConstants.textSizeXSmall.sp,
                color: appColors.textSecondary,
              ),
            ),
            SizedBox(height: AppConstants.spacingXSmall.h),
            Text(
              history.notes!,
              style: TextStyle(
                fontSize: AppConstants.textSizeSmall.sp,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
