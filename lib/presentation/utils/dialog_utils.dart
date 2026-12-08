import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_constants.dart';
import 'app_theme.dart';

/// Utility class for showing centralized themed dialogs throughout the app.
class DialogUtils {
  DialogUtils._();

  static RoundedRectangleBorder get _dialogShape => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      );

  static Color _foregroundFor(Color background, ColorScheme colorScheme) {
    if (background == colorScheme.error) return colorScheme.onError;
    if (background == colorScheme.primary) return colorScheme.onPrimary;
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : const Color(0xFF1A1A19);
  }

  /// Shows a loading dialog with optional message.
  static void showLoadingDialog(BuildContext context, {String? message}) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: _dialogShape,
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 32.r,
                  height: 32.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.8,
                    color: theme.colorScheme.primary,
                  ),
                ),
                SizedBox(height: AppConstants.spacingLarge.h),
                Text(
                  message ?? AppConstants.loadingText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Shows a generic confirmation dialog.
  static Future<bool?> showConfirmationDialog(
    BuildContext context, {
    required String title,
    required String content,
    String confirmText = AppConstants.confirmButtonText,
    String cancelText = AppConstants.cancelButtonText,
    Color? confirmColor,
    IconData? icon,
  }) async {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final effectiveConfirmColor = confirmColor ?? colorScheme.primary;
    final effectiveForegroundColor =
        _foregroundFor(effectiveConfirmColor, colorScheme);

    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: _dialogShape,
          titlePadding: EdgeInsets.fromLTRB(22.w, 22.h, 22.w, 10.h),
          contentPadding: EdgeInsets.fromLTRB(22.w, 0, 22.w, 18.h),
          actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
          title: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 36.r,
                  height: 36.r,
                  decoration: BoxDecoration(
                    color: effectiveConfirmColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    icon,
                    color: effectiveConfirmColor,
                    size: 20.sp,
                  ),
                ),
                SizedBox(width: 12.w),
              ],
              Expanded(child: Text(title)),
            ],
          ),
          content: Text(
            content,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14.sp,
              height: 1.45,
              color: appColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                cancelText,
                style: TextStyle(color: appColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: effectiveConfirmColor,
                foregroundColor: effectiveForegroundColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: 18.w,
                  vertical: 10.h,
                ),
              ),
              child: Text(confirmText),
            ),
          ],
        );
      },
    );
  }

  /// Show a confirmation dialog for deleting items.
  static Future<bool> showDeleteConfirmation(
    BuildContext context, {
    String title = 'Confirm Delete',
    String content = 'Are you sure you want to delete this item?',
    String confirmText = AppConstants.deleteButtonText,
    String cancelText = AppConstants.cancelButtonText,
  }) async {
    final result = await showConfirmationDialog(
      context,
      title: title,
      content: content,
      confirmText: confirmText,
      cancelText: cancelText,
      confirmColor: Theme.of(context).colorScheme.error,
      icon: Icons.delete_outline,
    );
    return result ?? false;
  }

  /// Show an information dialog with a title and message.
  static Future<void> showInfoDialog(
    BuildContext context, {
    required String title,
    required String message,
    String buttonText = 'OK',
  }) async {
    final appColors = context.appColors;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: _dialogShape,
          titlePadding: EdgeInsets.fromLTRB(22.w, 22.h, 22.w, 10.h),
          contentPadding: EdgeInsets.fromLTRB(22.w, 0, 22.w, 18.h),
          actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
          title: Text(title),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14.sp,
              height: 1.45,
              color: appColors.textSecondary,
            ),
          ),
          actions: <Widget>[
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
              ),
              child: Text(buttonText),
            ),
          ],
        );
      },
    );
  }
}
