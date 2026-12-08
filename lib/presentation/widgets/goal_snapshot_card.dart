import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/entities/financial_goal.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../viewmodels/goals_viewmodel.dart';
import 'app_progress_bar.dart';
import 'custom_card.dart';
import 'status_badge.dart';
import 'submit_button.dart';

class GoalSnapshotCard extends StatelessWidget {
  const GoalSnapshotCard({
    super.key,
    required this.activeGoals,
    required this.summary,
    required this.onManage,
    this.manageLabel = 'Manage',
    this.manageIcon = Icons.flag_circle,
    this.focusGoal,
    this.availableSavings,
    this.currency,
    this.recommendation,
    this.onAllocate,
    this.allocateLabel = 'Allocate',
    this.canAllocate = false,
    this.isAllocating = false,
  });

  final int activeGoals;
  final String summary;
  final FinancialGoal? focusGoal;
  final double? availableSavings;
  final String? currency;
  final GoalRecommendation? recommendation;
  final bool canAllocate;
  final bool isAllocating;
  final VoidCallback? onAllocate;
  final VoidCallback onManage;
  final String manageLabel;
  final IconData manageIcon;
  final String allocateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return CustomCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34.r,
                height: 34.r,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.flag_rounded,
                  size: 18.sp,
                  color: colorScheme.primary,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  'Goals Snapshot',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              StatusBadge(
                label: '$activeGoals active',
                color: colorScheme.primary,
                compact: true,
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            summary,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 13.sp,
              height: 1.4,
              color: appColors.textSecondary,
            ),
          ),
          if (availableSavings != null && availableSavings! > 0) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: appColors.success.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: appColors.success.withValues(alpha: 0.22),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 16.sp,
                    color: appColors.success,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'Available Savings',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w500,
                        color: appColors.success,
                      ),
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatAmount(
                      availableSavings!,
                      currency ?? 'MYR',
                    ),
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                      color: appColors.success,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (focusGoal != null) ...[
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Next focus · ${focusGoal!.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  '${focusGoal!.progressPercentage}%',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularFigures,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            AppProgressBar(
              value: focusGoal!.progress.clamp(0.0, 1.0),
              color: colorScheme.primary,
              height: 6.0,
            ),
            SizedBox(height: 5.h),
            Text(
              _buildProgressCaption(focusGoal!),
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 11.5.sp,
                color: appColors.textMuted,
              ),
            ),
          ],
          if (recommendation != null) ...[
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(11.w),
              decoration: BoxDecoration(
                color: colorScheme.secondary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: colorScheme.secondary.withValues(alpha: 0.2),
                  width: 0.8,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_graph_rounded,
                    size: 18.sp,
                    color: colorScheme.secondary,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recommendation!.title,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          recommendation!.description,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.sp,
                            height: 1.35,
                            color: appColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 14.h),
          Row(
            children: [
              if (onAllocate != null) ...[
                Expanded(
                  child: SubmitButton(
                    text: allocateLabel,
                    loadingText: 'Allocating...',
                    isLoading: isAllocating,
                    enabled: canAllocate && !isAllocating,
                    icon: Icons.auto_awesome,
                    color: canAllocate
                        ? appColors.success
                        : colorScheme.surfaceContainerHighest,
                    foregroundColor: canAllocate
                        ? appColors.onSuccess
                        : colorScheme.onSurfaceVariant,
                    height: 44,
                    onPressed: onAllocate!,
                  ),
                ),
                SizedBox(width: 8.w),
              ],
              Expanded(
                child: onAllocate != null
                    ? SubmitButton.tonal(
                        text: manageLabel,
                        icon: manageIcon,
                        color: colorScheme.primary,
                        height: 44,
                        onPressed: onManage,
                      )
                    : SubmitButton(
                        text: manageLabel,
                        isLoading: false,
                        icon: manageIcon,
                        color: colorScheme.primary,
                        height: 44,
                        onPressed: onManage,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _buildProgressCaption(FinancialGoal goal) {
    final days = goal.daysRemaining;
    final deadlineText =
        days <= 0 ? 'Deadline today' : '$days day${days == 1 ? '' : 's'} left';
    return '$deadlineText · ${goal.progressPercentage}% complete';
  }
}
