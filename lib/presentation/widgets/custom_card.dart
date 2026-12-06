import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

class CustomCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final double elevation;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Border? border;
  final VoidCallback? onTap;
  final bool showSplash;
  final double? width;
  final double? height;

  const CustomCard({
    super.key,
    required this.child,
    this.color,
    this.elevation = AppConstants.elevationStandard,
    this.borderRadius = AppConstants.borderRadiusLarge,
    this.padding,
    this.margin,
    this.border,
    this.onTap,
    this.showSplash = true,
    this.width,
    this.height,
  });

  EdgeInsetsGeometry get _defaultPadding => AppConstants.containerPaddingLarge;
  EdgeInsetsGeometry get _defaultMargin => AppConstants.cardMarginStandard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final effectiveColor = color ?? theme.cardColor;
    final isDarkMode = theme.brightness == Brightness.dark;
    final shadowColor = appColors.shadow.withAlpha(
      (255 * (isDarkMode ? AppConstants.opacityHigh : AppConstants.opacityOverlay))
          .toInt(),
    );

    final card = Container(
      width: width?.w,
      height: height?.h,
      margin: margin ?? _defaultMargin,
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: BorderRadius.circular(borderRadius.r),
        border: border,
        boxShadow: elevation > 0
            ? [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: (elevation * 2).r,
                  offset: Offset(0, elevation.h),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: padding ?? _defaultPadding,
        child: child,
      ),
    );

    if (onTap == null) {
      return card;
    }

    return showSplash
        ? Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(borderRadius.r),
              child: card,
            ),
          )
        : GestureDetector(
            onTap: onTap,
            child: card,
          );
  }

  /// Create a card with a title (and optional leading icon + trailing action)
  factory CustomCard.withTitle({
    Key? key,
    required String title,
    required Widget child,
    IconData? icon,
    Color? iconColor,
    Widget? trailing,
    Color? color,
    double? elevation,
    double? borderRadius,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    Border? border,
    VoidCallback? onTap,
    bool showSplash = true,
    double? width,
    double? height,
  }) {
    return CustomCard(
      key: key,
      color: color,
      elevation: elevation ?? AppConstants.elevationStandard,
      borderRadius: borderRadius ?? AppConstants.borderRadiusLarge,
      padding: padding,
      margin: margin,
      border: border,
      onTap: onTap,
      showSplash: showSplash,
      width: width,
      height: height,
      child: Builder(builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: iconColor ?? colorScheme.primary,
                    size: AppConstants.iconSizeMedium.sp,
                  ),
                  SizedBox(width: AppConstants.spacingSmall.w),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: AppConstants.textSizeXLarge.sp,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (trailing != null) ...[
                  SizedBox(width: AppConstants.spacingSmall.w),
                  trailing,
                ],
              ],
            ),
            SizedBox(height: AppConstants.spacingLarge.h),
            child,
          ],
        );
      }),
    );
  }

  /// Create a card with an action button
  factory CustomCard.withAction({
    Key? key,
    required Widget child,
    required String actionText,
    required VoidCallback onActionPressed,
    IconData? actionIcon,
    Color? color,
    double? elevation,
    double? borderRadius,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    Border? border,
    VoidCallback? onTap,
    bool showSplash = true,
    double? width,
    double? height,
  }) {
    return CustomCard(
      key: key,
      color: color,
      elevation: elevation ?? AppConstants.elevationStandard,
      borderRadius: borderRadius ?? AppConstants.borderRadiusLarge,
      padding: padding,
      margin: margin,
      border: border,
      onTap: onTap,
      showSplash: showSplash,
      width: width,
      height: height,
      child: Builder(builder: (context) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            child,
            SizedBox(height: AppConstants.spacingLarge.h),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onActionPressed,
                icon: Icon(
                  actionIcon ?? Icons.arrow_forward,
                  size: AppConstants.iconSizeSmall.sp,
                ),
                label: Text(actionText),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
