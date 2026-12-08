import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// Shared primary, tonal & outlined button component using centralized theme colors.
class SubmitButton extends StatelessWidget {
  final String text;
  final String loadingText;
  final bool isLoading;
  final VoidCallback onPressed;
  final Color? color;
  final Color? foregroundColor;
  final double borderRadius;
  final IconData? icon;
  final double? width;
  final double height;
  final bool enabled;
  final bool isOutlined;
  final bool isTonal;

  const SubmitButton({
    super.key,
    required this.text,
    this.loadingText = AppConstants.processingText,
    required this.isLoading,
    required this.onPressed,
    this.color,
    this.foregroundColor,
    this.borderRadius = AppConstants.borderRadiusMedium,
    this.icon,
    this.width,
    this.height = AppConstants.componentHeightStandard,
    this.enabled = true,
    this.isOutlined = false,
    this.isTonal = false,
  });

  /// Secondary outlined button variant sharing typography, spacing, and shape.
  const SubmitButton.outlined({
    super.key,
    required this.text,
    this.loadingText = AppConstants.processingText,
    this.isLoading = false,
    required this.onPressed,
    this.color,
    this.foregroundColor,
    this.borderRadius = AppConstants.borderRadiusMedium,
    this.icon,
    this.width,
    this.height = AppConstants.componentHeightStandard,
    this.enabled = true,
  })  : isOutlined = true,
        isTonal = false;

  /// Soft tonal button variant for secondary/fintech inline actions.
  const SubmitButton.tonal({
    super.key,
    required this.text,
    this.loadingText = AppConstants.processingText,
    this.isLoading = false,
    required this.onPressed,
    this.color,
    this.foregroundColor,
    this.borderRadius = AppConstants.borderRadiusMedium,
    this.icon,
    this.width,
    this.height = AppConstants.componentHeightStandard,
    this.enabled = true,
  })  : isOutlined = false,
        isTonal = true;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveColor = color ?? colorScheme.primary;
    final effectiveForeground = (isOutlined || isTonal)
        ? (foregroundColor ?? effectiveColor)
        : (foregroundColor ?? colorScheme.onPrimary);
    final isButtonEnabled = enabled && !isLoading;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius.r),
    );
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: 12.w,
      vertical: AppConstants.spacingSmall.h,
    );

    final content = isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 16.r,
                height: 16.r,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: effectiveForeground,
                ),
              ),
              SizedBox(width: AppConstants.spacingSmall.w + 2.w),
              Flexible(
                child: Text(
                  loadingText,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: effectiveForeground,
                  ),
                ),
              ),
            ],
          )
        : _buildButtonContent(effectiveForeground);

    return SizedBox(
      width: width?.w,
      height: height.h,
      child: isOutlined
          ? OutlinedButton(
              onPressed: isButtonEnabled ? onPressed : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: effectiveForeground,
                side: BorderSide(
                  color: isButtonEnabled
                      ? effectiveColor.withValues(alpha: 0.45)
                      : effectiveColor.withValues(alpha: 0.18),
                  width: 1,
                ),
                padding: buttonPadding,
                shape: shape,
              ),
              child: content,
            )
          : isTonal
              ? TextButton(
                  onPressed: isButtonEnabled ? onPressed : null,
                  style: TextButton.styleFrom(
                    backgroundColor: isButtonEnabled
                        ? effectiveColor.withValues(alpha: 0.12)
                        : effectiveColor.withValues(alpha: 0.06),
                    foregroundColor: effectiveForeground,
                    padding: buttonPadding,
                    shape: shape,
                  ),
                  child: content,
                )
              : ElevatedButton(
                  onPressed: isButtonEnabled ? onPressed : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: effectiveColor,
                    foregroundColor: effectiveForeground,
                    disabledBackgroundColor:
                        effectiveColor.withValues(alpha: 0.35),
                    disabledForegroundColor:
                        effectiveForeground.withValues(alpha: 0.8),
                    padding: buttonPadding,
                    shape: shape,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                  ),
                  child: content,
                ),
    );
  }

  Widget _buildButtonContent(Color textColor) {
    final textStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: 14.5.sp,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      color: textColor,
    );

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18.sp, color: textColor),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ],
      );
    }

    return Text(
      text,
      overflow: TextOverflow.ellipsis,
      style: textStyle,
    );
  }
}
