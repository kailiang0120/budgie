import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;
import '../../domain/entities/financial_goal.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'custom_card.dart';
import 'status_badge.dart';

/// Clean fintech card displaying completed goal history.
class GoalHistoryCard extends StatelessWidget {
  final GoalHistory history;
  final String? currency;
  final VoidCallback? onTap;

  const GoalHistoryCard({
    super.key,
    required this.history,
    this.currency,
    this.onTap,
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
        CurrencyFormatter.formatAmount(history.targetAmount, activeCurrency);
    final formattedFinal =
        CurrencyFormatter.formatAmount(history.finalAmount, activeCurrency);
    final completedDate =
        DateFormat('d MMM yyyy').format(history.completedDate);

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
                  color: history.icon.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  history.icon.icon,
                  color: history.icon.color,
                  size: 20.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      history.title,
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
                      'Completed $completedDate',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              StatusBadge(
                label: '${history.achievementPercentage}%',
                color: history.icon.color,
                compact: true,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.35 : 0.5,
              ),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HistoryMetric(
                    label: 'Target',
                    value: formattedTarget,
                    labelColor: appColors.textSecondary,
                    valueColor: colorScheme.onSurface,
                  ),
                ),
                Expanded(
                  child: _HistoryMetric(
                    label: 'Achieved',
                    value: formattedFinal,
                    labelColor: appColors.textSecondary,
                    valueColor: appColors.success,
                  ),
                ),
                Expanded(
                  child: _HistoryMetric(
                    label: 'Duration',
                    value: '${history.daysTaken}d',
                    labelColor: appColors.textSecondary,
                    valueColor: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (history.notes != null && history.notes!.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              history.notes!,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 12.sp,
                color: appColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;

  const _HistoryMetric({
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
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
              fontSize: 12.5.sp,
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
