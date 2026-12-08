import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;
import '../../domain/entities/financial_goal.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'app_progress_bar.dart';
import 'state_placeholder.dart';
import 'status_badge.dart';
import 'submit_button.dart';

/// Dialog for previewing funding distribution before allocation.
class FundingPreviewDialog extends StatelessWidget {
  final double availableSavings;
  final Map<String, double> distribution;
  final List<FinancialGoal> goals;
  final VoidCallback onConfirm;

  const FundingPreviewDialog({
    super.key,
    required this.availableSavings,
    required this.distribution,
    required this.goals,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final currency = di.sl.isRegistered<SettingsService>()
        ? di.sl<SettingsService>().currency
        : 'MYR';
    final appColors = context.appColors;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final totalAllocated =
        distribution.values.fold(0.0, (sum, amount) => sum + amount);

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLarge.w,
        vertical: AppConstants.spacingXXLarge.h,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Section
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppConstants.spacingXLarge.w,
                AppConstants.spacingXLarge.h,
                AppConstants.spacingMedium.w,
                AppConstants.spacingMedium.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40.r,
                        height: 40.r,
                        decoration: BoxDecoration(
                          color: appColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.savings_outlined,
                          color: appColors.success,
                          size: 22.sp,
                        ),
                      ),
                      SizedBox(width: AppConstants.spacingMedium.w),
                      Expanded(
                        child: Text(
                          'Funding Preview',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeXLarge.sp,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          size: AppConstants.iconSizeMedium.sp,
                          color: appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppConstants.spacingMedium.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingMedium.w,
                      vertical: AppConstants.spacingMedium.h,
                    ),
                    decoration: BoxDecoration(
                      color: appColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Available',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeMedium.sp,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatAmount(
                              availableSavings, currency),
                          style: AppTheme.tabular(
                            TextStyle(
                              fontSize: AppConstants.textSizeLarge.sp,
                              fontWeight: FontWeight.w700,
                              color: appColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Divider(
              height: 1,
              thickness: 0.75,
              color: theme.dividerColor.withValues(alpha: 0.6),
            ),

            // Content Section
            Flexible(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXLarge.w,
                  vertical: AppConstants.spacingLarge.h,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Distribution',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeMedium.sp,
                        fontWeight: FontWeight.w600,
                        color: appColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingSmall.h),
                    if (distribution.isEmpty)
                      const EmptyStateWidget(
                        icon: Icons.info_outline,
                        title: 'No funding allocation planned.',
                        compact: true,
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: distribution.entries.length,
                          itemBuilder: (context, index) {
                            final entry = distribution.entries.elementAt(index);
                            final goalId = entry.key;
                            final amount = entry.value;
                            final goal =
                                goals.firstWhere((g) => g.id == goalId);
                            final willComplete =
                                _isGoalCompletable(goal, amount);
                            final newPct = _calculateNewProgress(goal, amount);

                            return Container(
                              margin: EdgeInsets.only(
                                  bottom: AppConstants.spacingSmall.h),
                              padding: AppConstants.containerPaddingMedium,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(14.r),
                                border: Border.all(
                                  color: theme.dividerColor
                                      .withValues(alpha: 0.55),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 36.r,
                                        height: 36.r,
                                        decoration: BoxDecoration(
                                          color: goal.icon.color
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(10.r),
                                        ),
                                        child: Icon(
                                          goal.icon.icon,
                                          color: goal.icon.color,
                                          size: AppConstants.iconSizeSmall.sp,
                                        ),
                                      ),
                                      SizedBox(
                                          width: AppConstants.spacingMedium.w),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    goal.title,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: AppConstants
                                                          .textSizeMedium.sp,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                                if (willComplete) ...[
                                                  SizedBox(
                                                      width: AppConstants
                                                          .spacingXSmall.w),
                                                  StatusBadge(
                                                    label: 'Complete',
                                                    color: appColors.success,
                                                    compact: true,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            SizedBox(height: 2.h),
                                            Text(
                                              '${goal.progressPercentage}% → $newPct%',
                                              style: AppTheme.tabular(
                                                TextStyle(
                                                  fontSize: AppConstants
                                                      .textSizeSmall.sp,
                                                  color:
                                                      appColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(
                                          width: AppConstants.spacingSmall.w),
                                      Text(
                                        CurrencyFormatter.formatAmount(
                                            amount, currency),
                                        style: AppTheme.tabular(
                                          TextStyle(
                                            fontSize:
                                                AppConstants.textSizeMedium.sp,
                                            fontWeight: FontWeight.w700,
                                            color: goal.icon.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: AppConstants.spacingSmall.h),
                                  AppProgressBar(
                                    value: newPct / 100.0,
                                    color: willComplete
                                        ? appColors.success
                                        : goal.icon.color,
                                    height: 5.0,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    SizedBox(height: AppConstants.spacingSmall.h),
                    if (distribution.isNotEmpty)
                      Container(
                        padding: AppConstants.containerPaddingMedium,
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Allocated',
                              style: TextStyle(
                                fontSize: AppConstants.textSizeMedium.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatAmount(
                                  totalAllocated, currency),
                              style: AppTheme.tabular(
                                TextStyle(
                                  fontSize: AppConstants.textSizeLarge.sp,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            Divider(
              height: 1,
              thickness: 0.75,
              color: theme.dividerColor.withValues(alpha: 0.6),
            ),

            // Action buttons
            Padding(
              padding: EdgeInsets.all(AppConstants.spacingLarge.w),
              child: Row(
                children: [
                  Expanded(
                    child: SubmitButton.outlined(
                      text: 'Cancel',
                      color: appColors.textSecondary,
                      borderRadius: AppConstants.borderRadiusMedium,
                      height: 46.0,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  SizedBox(width: AppConstants.spacingMedium.w),
                  Expanded(
                    flex: 2,
                    child: SubmitButton(
                      text: 'Confirm',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: false,
                      enabled: distribution.isNotEmpty,
                      color: appColors.success,
                      foregroundColor: appColors.onSuccess,
                      borderRadius: AppConstants.borderRadiusMedium,
                      height: 46.0,
                      onPressed: () {
                        Navigator.of(context).pop();
                        onConfirm();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _calculateNewProgress(FinancialGoal goal, double additionalAmount) {
    final newAmount = goal.currentAmount + additionalAmount;
    final newProgress = goal.targetAmount > 0
        ? (newAmount / goal.targetAmount).clamp(0.0, 1.0)
        : 0.0;
    return (newProgress * 100).round();
  }

  bool _isGoalCompletable(FinancialGoal goal, double additionalAmount) {
    return (goal.currentAmount + additionalAmount) >= goal.targetAmount;
  }
}

/// Show the funding preview dialog.
Future<void> showFundingPreviewDialog({
  required BuildContext context,
  required double availableSavings,
  required Map<String, double> distribution,
  required List<FinancialGoal> goals,
  required VoidCallback onConfirm,
}) async {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return FundingPreviewDialog(
        availableSavings: availableSavings,
        distribution: distribution,
        goals: goals,
        onConfirm: onConfirm,
      );
    },
  );
}
