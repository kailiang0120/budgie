import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// Shared primary & outlined button component using centralized theme colors.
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

  const SubmitButton({
    super.key,
    required this.text,
    this.loadingText = AppConstants.processingText,
    required this.isLoading,
    required this.onPressed,
    this.color,
    this.foregroundColor,
    this.borderRadius = AppConstants.borderRadiusCircular,
    this.icon,
    this.width,
    this.height = 45.0,
    this.enabled = true,
    this.isOutlined = false,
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
    this.borderRadius = AppConstants.borderRadiusLarge,
    this.icon,
    this.width,
    this.height = 45.0,
    this.enabled = true,
  }) : isOutlined = true;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveColor = color ?? colorScheme.primary;
    final effectiveForeground = isOutlined
        ? (foregroundColor ?? effectiveColor)
        : (foregroundColor ?? colorScheme.onPrimary);
    final isButtonEnabled = enabled && !isLoading;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius.r),
    );
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: AppConstants.spacingMedium.w,
      vertical: AppConstants.spacingSmall.h,
    );

    final content = isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: AppConstants.iconSizeSmall.w,
                height: AppConstants.iconSizeSmall.h,
                child: CircularProgressIndicator(
                  strokeWidth: 2.w,
                  color: effectiveForeground,
                ),
              ),
              SizedBox(width: AppConstants.spacingMedium.w),
              Flexible(
                child: Text(
                  loadingText,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: AppConstants.textSizeMedium.sp,
                    fontWeight: FontWeight.w500,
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
                      ? effectiveColor
                      : effectiveColor
                          .withAlpha((255 * AppConstants.opacityMedium).toInt()),
                ),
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
                disabledBackgroundColor: effectiveColor
                    .withAlpha((255 * AppConstants.opacityMedium).toInt()),
                disabledForegroundColor: effectiveForeground
                    .withAlpha((255 * AppConstants.opacityFull).toInt()),
                padding: buttonPadding,
                shape: shape,
                elevation: AppConstants.elevationStandard,
              ),
              child: content,
            ),
    );
  }

  Widget _buildButtonContent(Color textColor) {
    final textStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: AppConstants.textSizeLarge.sp,
      fontWeight: FontWeight.w500,
      color: textColor,
    );

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: AppConstants.iconSizeMedium.sp, color: textColor),
          SizedBox(width: AppConstants.spacingSmall.w),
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
