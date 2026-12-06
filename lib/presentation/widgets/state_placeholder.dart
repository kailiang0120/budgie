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
    final effectiveIconSize = compact ? 48.0.sp : 64.0.sp;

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
            Icon(
              icon,
              size: effectiveIconSize,
              color: iconColor ?? appColors.textMuted,
            ),
            SizedBox(
              height: (compact
                      ? AppConstants.spacingSmall
                      : AppConstants.spacingLarge)
                  .h,
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: (compact
                        ? AppConstants.textSizeMedium
                        : AppConstants.textSizeLarge)
                    .sp,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              SizedBox(height: AppConstants.spacingSmall.h),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppConstants.textSizeSmall.sp,
                  color: appColors.textSecondary,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppConstants.spacingXXLarge.h),
              SubmitButton(
                text: actionLabel!,
                icon: actionIcon,
                isLoading: false,
                onPressed: onAction!,
                width: 220,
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
            Icon(
              icon,
              size: 48.sp,
              color: colorScheme.error,
            ),
            SizedBox(height: AppConstants.spacingLarge.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppConstants.textSizeLarge.sp,
                fontWeight: FontWeight.w600,
                color: colorScheme.error,
              ),
            ),
            SizedBox(height: AppConstants.spacingSmall.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppConstants.textSizeSmall.sp,
                color: appColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppConstants.spacingLarge.h),
              SubmitButton(
                text: actionLabel!,
                icon: actionIcon,
                isLoading: false,
                onPressed: onAction!,
                width: 220,
              ),
            ],
            if (secondaryActionLabel != null && onSecondaryAction != null) ...[
              SizedBox(height: AppConstants.spacingSmall.h),
              SubmitButton.outlined(
                text: secondaryActionLabel!,
                onPressed: onSecondaryAction!,
                width: 220,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
