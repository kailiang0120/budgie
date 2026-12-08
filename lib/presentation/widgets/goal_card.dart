import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;
import '../../domain/entities/financial_goal.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'app_progress_bar.dart';
import 'custom_card.dart';
import 'status_badge.dart';

/// Clean fintech card displaying an active financial goal and progress.
class GoalCard extends StatelessWidget {
  final FinancialGoal goal;
  final String? currency;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onComplete;
  final bool showActions;

  const GoalCard({
    super.key,
    required this.goal,
    this.currency,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onComplete,
    this.showActions = true,
  });

  String _resolveCurrency() {
    if (currency != null && currency!.isNotEmpty) return currency!;
    if (di.sl.isRegistered<SettingsService>()) {
      return di.sl<SettingsService>().currency;
    }
    return 'MYR';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final activeCurrency = _resolveCurrency();
    final formattedTarget =
        CurrencyFormatter.formatAmount(goal.targetAmount, activeCurrency);
    final formattedCurrent =
        CurrencyFormatter.formatAmount(goal.currentAmount, activeCurrency);
    final deadlineFormatted = DateFormat('MMM yyyy').format(goal.deadline);

    Color statusColor = goal.icon.color;
    if (goal.isOverdue) {
      statusColor = colorScheme.error;
    } else if (goal.progressPercentage >= 90) {
      statusColor = appColors.success;
    }

    return CustomCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(16.w),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: goal.icon.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  goal.icon.icon,
                  color: goal.icon.color,
                  size: 20.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Target · $deadlineFormatted'
                      '${goal.daysRemaining > 0 ? ' · ${goal.daysRemaining}d left' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.sp,
                        color: goal.isOverdue
                            ? colorScheme.error
                            : appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              StatusBadge(
                label: '${goal.progressPercentage}%',
                color: statusColor,
                compact: true,
              ),
            ],
          ),
          SizedBox(height: 14.h),
          AppProgressBar(
            value: goal.progress,
            color: statusColor,
            height: 6.0,
          ),
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formattedCurrent,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  fontFeatures: AppTheme.tabularFigures,
                  color: colorScheme.onSurface,
                ),
              ),
              Text(
                'of $formattedTarget',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12.5.sp,
                  fontFeatures: AppTheme.tabularFigures,
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ),
          if (showActions &&
              (onEdit != null || onDelete != null || onComplete != null)) ...[
            SizedBox(height: 10.h),
            Divider(height: 1, color: appColors.borderSubtle),
            SizedBox(height: 6.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onEdit != null)
                  _GoalActionButton(
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    color: appColors.textSecondary,
                    onTap: onEdit!,
                  ),
                if (onDelete != null) ...[
                  SizedBox(width: 6.w),
                  _GoalActionButton(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete',
                    color: colorScheme.error,
                    onTap: onDelete!,
                  ),
                ],
                if (onComplete != null) ...[
                  SizedBox(width: 6.w),
                  _GoalActionButton(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Complete',
                    color: appColors.success,
                    onTap: onComplete!,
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

class _GoalActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _GoalActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15.sp, color: color),
              SizedBox(width: 4.w),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
