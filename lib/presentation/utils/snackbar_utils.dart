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
    final colorScheme = Theme.of(context).colorScheme;
    _show(
      context,
      message: message,
      backgroundColor: appColors.textSecondary,
      foregroundColor: colorScheme.onPrimary,
      duration: duration,
      floating: floating,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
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
        content: Text(
          message,
          style: TextStyle(color: foregroundColor),
        ),
        backgroundColor: backgroundColor,
        duration: duration,
        behavior:
            floating ? SnackBarBehavior.floating : SnackBarBehavior.fixed,
        margin: floating ? EdgeInsets.all(AppConstants.spacingLarge.w) : null,
        shape: floating
            ? RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(AppConstants.borderRadiusSmall.r),
              )
            : null,
      ),
    );
  }
}
