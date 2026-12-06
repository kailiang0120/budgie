import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/financial_goal.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'app_progress_bar.dart';
import 'custom_card.dart';

/// A reusable card widget for displaying financial goals.
class GoalCard extends StatelessWidget {
  final FinancialGoal goal;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onComplete;
  final bool showActions;

  const GoalCard({
    super.key,
    required this.goal,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onComplete,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final formattedTarget =
        CurrencyFormatter.formatAmount(goal.targetAmount, 'MYR');
    final formattedCurrent =
        CurrencyFormatter.formatAmount(goal.currentAmount, 'MYR');
    final deadlineFormatted = DateFormat('MMM yyyy').format(goal.deadline);

    Color statusColor = goal.icon.color;
    if (goal.isOverdue) {
      statusColor = colorScheme.error;
    } else if (goal.progressPercentage >= 90) {
      statusColor = appColors.success;
    }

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
                  color: goal.icon.color
                      .withAlpha((255 * AppConstants.opacityOverlay).toInt()),
                  borderRadius:
                      BorderRadius.circular(AppConstants.borderRadiusSmall.r),
                ),
                child: Icon(
                  goal.icon.icon,
                  color: goal.icon.color,
                  size: AppConstants.iconSizeMedium.sp,
                ),
              ),
              SizedBox(width: AppConstants.spacingMedium.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: TextStyle(
                        fontSize: AppConstants.textSizeLarge.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Target by $deadlineFormatted',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeSmall.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${goal.progressPercentage}%',
                style: TextStyle(
                  fontSize: AppConstants.textSizeLarge.sp,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ],
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          AppProgressBar(
            value: goal.progress,
            color: statusColor,
            height: 6.0,
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formattedCurrent,
                style: TextStyle(
                  fontSize: AppConstants.textSizeMedium.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                formattedTarget,
                style: TextStyle(
                  fontSize: AppConstants.textSizeMedium.sp,
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ),
          if (goal.daysRemaining > 0) ...[
            SizedBox(height: AppConstants.spacingSmall.h),
            Text(
              '${goal.daysRemaining} days remaining',
              style: TextStyle(
                fontSize: AppConstants.textSizeSmall.sp,
                color:
                    goal.isOverdue ? colorScheme.error : appColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (showActions) ...[
            SizedBox(height: AppConstants.spacingMedium.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onEdit != null)
                  IconButton(
                    icon: Icon(
                      Icons.edit,
                      size: AppConstants.iconSizeSmall.sp,
                      color: appColors.textSecondary,
                    ),
                    onPressed: onEdit,
                    tooltip: 'Edit Goal',
                    constraints: const BoxConstraints(),
                    padding: AppConstants.containerPaddingSmall,
                  ),
                if (onDelete != null) ...[
                  SizedBox(width: AppConstants.spacingSmall.w),
                  IconButton(
                    icon: Icon(
                      Icons.delete,
                      size: AppConstants.iconSizeSmall.sp,
                      color: appColors.textSecondary,
                    ),
                    onPressed: onDelete,
                    tooltip: 'Delete Goal',
                    constraints: const BoxConstraints(),
                    padding: AppConstants.containerPaddingSmall,
                  ),
                ],
                if (onComplete != null) ...[
                  SizedBox(width: AppConstants.spacingSmall.w),
                  IconButton(
                    icon: Icon(
                      Icons.check_circle,
                      size: AppConstants.iconSizeSmall.sp,
                      color: appColors.success,
                    ),
                    onPressed: onComplete,
                    tooltip: 'Mark as Complete',
                    constraints: const BoxConstraints(),
                    padding: AppConstants.containerPaddingSmall,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
