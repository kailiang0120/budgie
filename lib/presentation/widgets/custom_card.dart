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
  final bool tonal;
  final bool showBorder;
  final Color? borderColor;
  final bool showShadow;

  const CustomCard({
    super.key,
    required this.child,
    this.color,
    this.elevation = 0,
    this.borderRadius = AppConstants.borderRadiusLarge,
    this.padding,
    this.margin,
    this.border,
    this.onTap,
    this.showSplash = true,
    this.width,
    this.height,
    this.tonal = false,
    this.showBorder = true,
    this.borderColor,
    this.showShadow = false,
  });

  EdgeInsetsGeometry get _defaultPadding => EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLarge.w,
        vertical: AppConstants.spacingMedium.h + 2.h,
      );

  EdgeInsetsGeometry get _defaultMargin => AppConstants.cardMarginStandard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final isDarkMode = theme.brightness == Brightness.dark;

    final effectiveColor = color ??
        (tonal
            ? colorScheme.primary.withValues(alpha: isDarkMode ? 0.08 : 0.05)
            : theme.cardColor);

    final Border? effectiveBorder = border ??
        (showBorder
            ? Border.all(
                color: borderColor ??
                    (tonal
                        ? colorScheme.primary.withValues(alpha: 0.22)
                        : appColors.borderSubtle),
                width: 1,
              )
            : null);

    final radius = BorderRadius.circular(borderRadius.r);

    final List<BoxShadow>? boxShadow = (showShadow || elevation > 0)
        ? [
            BoxShadow(
              color: appColors.shadow.withValues(
                alpha: isDarkMode ? 0.20 : 0.05,
              ),
              blurRadius: (elevation > 0 ? elevation * 3 : 8).r,
              offset: Offset(0, (elevation > 0 ? elevation : 2).h),
            ),
          ]
        : null;

    final Widget content = Padding(
      padding: padding ?? _defaultPadding,
      child: child,
    );

    final Widget surface = Container(
      width: width?.w,
      height: height?.h,
      margin: margin ?? _defaultMargin,
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: radius,
        border: effectiveBorder,
        boxShadow: boxShadow,
      ),
      child: onTap != null && showSplash
          ? ClipRRect(
              borderRadius: radius,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: radius,
                  child: content,
                ),
              ),
            )
          : content,
    );

    if (onTap != null && !showSplash) {
      return GestureDetector(
        onTap: onTap,
        child: surface,
      );
    }

    return surface;
  }

  /// Create a card with a clean fintech header (tinted icon badge + title + optional trailing).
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
    bool tonal = false,
    bool showBorder = true,
    Color? borderColor,
    bool showShadow = false,
  }) {
    return CustomCard(
      key: key,
      color: color,
      elevation: elevation ?? 0,
      borderRadius: borderRadius ?? AppConstants.borderRadiusLarge,
      padding: padding,
      margin: margin,
      border: border,
      onTap: onTap,
      showSplash: showSplash,
      width: width,
      height: height,
      tonal: tonal,
      showBorder: showBorder,
      borderColor: borderColor,
      showShadow: showShadow,
      child: Builder(builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final resolvedIconColor = iconColor ?? colorScheme.primary;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 32.r,
                    height: 32.r,
                    decoration: BoxDecoration(
                      color: resolvedIconColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      icon,
                      color: resolvedIconColor,
                      size: 18.sp,
                    ),
                  ),
                  SizedBox(width: AppConstants.spacingMedium.w),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15.5.sp,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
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

  /// Create a card with an action button.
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
      elevation: elevation ?? 0,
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
            SizedBox(height: AppConstants.spacingMedium.h),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onActionPressed,
                icon: Icon(
                  actionIcon ?? Icons.arrow_forward_rounded,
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
