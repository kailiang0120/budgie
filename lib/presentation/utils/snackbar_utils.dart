import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_constants.dart';
import 'app_theme.dart';

/// Centralized SnackBar helpers using the active theme and [AppColorTokens].
class SnackbarUtils {
  SnackbarUtils._();

  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    bool floating = true,
  }) {
    final appColors = context.appColors;
    _show(
      context,
      message: message,
      icon: Icons.check_circle_rounded,
      backgroundColor: appColors.success,
      foregroundColor: appColors.onSuccess,
      duration: duration,
      floating: floating,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    bool floating = true,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    _show(
      context,
      message: message,
      icon: Icons.error_rounded,
      backgroundColor: colorScheme.error,
      foregroundColor: colorScheme.onError,
      duration: duration,
      floating: floating,
    );
  }

  static void showWarning(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    bool floating = true,
  }) {
    final appColors = context.appColors;
    _show(
      context,
      message: message,
      icon: Icons.warning_rounded,
      backgroundColor: appColors.warning,
      foregroundColor: appColors.onWarning,
      duration: duration,
      floating: floating,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    bool floating = true,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    _show(
      context,
      message: message,
      icon: Icons.info_rounded,
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      duration: duration,
      floating: floating,
    );
  }

  static void showNeutral(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    bool floating = true,
  }) {
    final appColors = context.appColors;
    final bg = appColors.textSecondary;
    final fg =
        ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
            ? Colors.white
            : const Color(0xFF1A1A19);
    _show(
      context,
      message: message,
      icon: Icons.notifications_none_rounded,
      backgroundColor: bg,
      foregroundColor: fg,
      duration: duration,
      floating: floating,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color backgroundColor,
    required Color foregroundColor,
    required Duration duration,
    required bool floating,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, size: 18.sp, color: foregroundColor),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: foregroundColor,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        elevation: 0,
        duration: duration,
        behavior:
            floating ? SnackBarBehavior.floating : SnackBarBehavior.fixed,
        margin: floating ? EdgeInsets.all(AppConstants.spacingLarge.w) : null,
        shape: floating
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              )
            : null,
      ),
    );
  }
}
