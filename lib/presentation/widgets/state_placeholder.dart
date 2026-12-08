import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import 'submit_button.dart';

/// Shared empty-state placeholder using centralized theme colors and typography.
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool compact;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconColor,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;
    final resolvedIconColor = iconColor ?? colorScheme.primary;
    final medallionSize = compact ? 52.0.r : 64.0.r;
    final iconSize = compact ? 26.0.sp : 30.0.sp;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(
          (compact ? AppConstants.spacingLarge : AppConstants.spacingXXLarge)
              .w,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: medallionSize,
              height: medallionSize,
              decoration: BoxDecoration(
                color: (iconColor ?? colorScheme.primary).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(
                  color:
                      (iconColor ?? colorScheme.primary).withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                size: iconSize,
                color: iconColor ?? resolvedIconColor,
              ),
            ),
            SizedBox(
              height: (compact
                      ? AppConstants.spacingMedium
                      : AppConstants.spacingLarge)
                  .h,
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: (compact ? 15.0 : 17.0).sp,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              SizedBox(height: 6.h),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13.sp,
                  height: 1.45,
                  color: appColors.textSecondary,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppConstants.spacingXLarge.h),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: 168.w),
                child: SubmitButton(
                  text: actionLabel!,
                  icon: actionIcon,
                  isLoading: false,
                  onPressed: onAction!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shared error-state placeholder with optional primary/secondary actions.
class ErrorStateWidget extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  const ErrorStateWidget({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.error_outline,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return Center(
      child: Padding(
        padding: AppConstants.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 58.r,
              height: 58.r,
              decoration: BoxDecoration(
                color: colorScheme.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(
                  color: colorScheme.error.withValues(alpha: 0.24),
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                size: 28.sp,
                color: colorScheme.error,
              ),
            ),
            SizedBox(height: AppConstants.spacingLarge.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 17.sp,
                fontWeight: FontWeight.w600,
                color: colorScheme.error,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13.sp,
                height: 1.45,
                color: appColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppConstants.spacingXLarge.h),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: 168.w),
                child: SubmitButton(
                  text: actionLabel!,
                  icon: actionIcon,
                  isLoading: false,
                  onPressed: onAction!,
                ),
              ),
            ],
            if (secondaryActionLabel != null && onSecondaryAction != null) ...[
              SizedBox(height: AppConstants.spacingSmall.h),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: 168.w),
                child: SubmitButton.outlined(
                  text: secondaryActionLabel!,
                  onPressed: onSecondaryAction!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
