import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/entities/financial_goal.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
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
    const currency = 'MYR';
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;
    final totalAllocated =
        distribution.values.fold(0.0, (sum, amount) => sum + amount);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge.r),
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Section
            Container(
              padding: AppConstants.containerPaddingLarge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppConstants.borderRadiusLarge.r),
                  topRight: Radius.circular(AppConstants.borderRadiusLarge.r),
                ),
                gradient: LinearGradient(
                  colors: [
                    appColors.success
                        .withAlpha((255 * AppConstants.opacityOverlay).toInt()),
                    appColors.success.withAlpha((255 * 0.05).toInt()),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: AppConstants.containerPaddingMedium,
                        decoration: BoxDecoration(
                          color: appColors.success.withAlpha(
                              (255 * AppConstants.opacityMedium).toInt()),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.preview,
                          color: appColors.success,
                          size: AppConstants.iconSizeLarge.sp,
                        ),
                      ),
                      SizedBox(width: AppConstants.spacingMedium.w),
                      Expanded(
                        child: Text(
                          'Funding Preview',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeXLarge.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppConstants.spacingLarge.h),
                  Container(
                    padding: AppConstants.containerPaddingMedium,
                    decoration: BoxDecoration(
                      color: appColors.success
                          .withAlpha((255 * AppConstants.opacityLow).toInt()),
                      borderRadius: BorderRadius.circular(
                          AppConstants.borderRadiusMedium.r),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Amount to Allocate:',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeMedium.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatAmount(
                              availableSavings, currency),
                          style: TextStyle(
                            fontSize: AppConstants.textSizeLarge.sp,
                            fontWeight: FontWeight.bold,
                            color: appColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Content Section
            Flexible(
              child: Padding(
                padding: AppConstants.containerPaddingLarge,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Distribution Plan:',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeLarge.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingMedium.h),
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

                            return Container(
                              margin: EdgeInsets.only(
                                  bottom: AppConstants.spacingSmall.h),
                              padding: AppConstants.containerPaddingMedium,
                              decoration: BoxDecoration(
                                color: goal.icon.color
                                    .withAlpha((255 * 0.05).toInt()),
                                border: Border.all(
                                  color: goal.icon.color.withAlpha(
                                      (255 * AppConstants.opacityMedium)
                                          .toInt()),
                                ),
                                borderRadius: BorderRadius.circular(
                                    AppConstants.borderRadiusMedium.r),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: AppConstants.containerPaddingSmall,
                                    decoration: BoxDecoration(
                                      color: goal.icon.color.withAlpha(
                                          (255 * AppConstants.opacityLow)
                                              .toInt()),
                                      borderRadius: BorderRadius.circular(
                                          AppConstants.borderRadiusSmall.r),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                goal.title,
                                                style: TextStyle(
                                                  fontSize: AppConstants
                                                      .textSizeMedium.sp,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            if (willComplete)
                                              StatusBadge(
                                                label: 'COMPLETE!',
                                                color: appColors.onSuccess,
                                                backgroundColor:
                                                    appColors.success,
                                                compact: true,
                                              ),
                                          ],
                                        ),
                                        SizedBox(
                                            height:
                                                AppConstants.spacingXSmall.h),
                                        Text(
                                          'Progress: ${goal.progressPercentage}% → ${_calculateNewProgress(goal, amount)}%',
                                          style: TextStyle(
                                            fontSize:
                                                AppConstants.textSizeSmall.sp,
                                            color: appColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        CurrencyFormatter.formatAmount(
                                            amount, currency),
                                        style: TextStyle(
                                          fontSize:
                                              AppConstants.textSizeMedium.sp,
                                          fontWeight: FontWeight.bold,
                                          color: goal.icon.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    SizedBox(height: AppConstants.spacingLarge.h),
                    if (distribution.isNotEmpty)
                      Container(
                        padding: AppConstants.containerPaddingMedium,
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(
                              AppConstants.borderRadiusMedium.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Allocated:',
                              style: TextStyle(
                                fontSize: AppConstants.textSizeMedium.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatAmount(
                                  totalAllocated, currency),
                              style: TextStyle(
                                fontSize: AppConstants.textSizeLarge.sp,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Action buttons
            Padding(
              padding: AppConstants.containerPaddingLarge,
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        AppConstants.cancelButtonText,
                        style: TextStyle(
                          fontSize: AppConstants.textSizeMedium.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: AppConstants.spacingMedium.w),
                  Expanded(
                    flex: 2,
                    child: SubmitButton(
                      text: 'Confirm Allocation',
                      icon: Icons.check_circle_outline,
                      isLoading: false,
                      enabled: distribution.isNotEmpty,
                      color: appColors.success,
                      foregroundColor: appColors.onSuccess,
                      borderRadius: AppConstants.borderRadiusLarge,
                      height: AppConstants.componentHeightStandard,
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
