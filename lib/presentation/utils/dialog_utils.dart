import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_constants.dart';

/// Utility class for showing centralized themed dialogs throughout the app.
class DialogUtils {
  DialogUtils._();

  static RoundedRectangleBorder get _dialogShape => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge.r),
      );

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
            padding: EdgeInsets.all(AppConstants.spacingXLarge.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
                SizedBox(height: AppConstants.spacingLarge.h),
                Text(
                  message ?? AppConstants.loadingText,
                  style: TextStyle(
                    fontSize: AppConstants.textSizeSmall.sp,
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
    final effectiveConfirmColor = confirmColor ?? colorScheme.primary;
    final effectiveForegroundColor = confirmColor == colorScheme.error
        ? colorScheme.onError
        : colorScheme.onPrimary;

    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: _dialogShape,
          title: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: effectiveConfirmColor,
                  size: AppConstants.iconSizeLarge.sp,
                ),
                SizedBox(width: AppConstants.spacingSmall.w),
              ],
              Expanded(child: Text(title)),
            ],
          ),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(cancelText),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: effectiveConfirmColor,
                foregroundColor: effectiveForegroundColor,
                padding: EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingLarge.w,
                  vertical: AppConstants.spacingSmall.h,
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
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: _dialogShape,
          title: Text(title),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(buttonText),
            ),
          ],
        );
      },
    );
  }
}
