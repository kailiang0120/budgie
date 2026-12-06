import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// Shared rounded progress bar using centralized track & theme colors.
class AppProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final Color? backgroundColor;
  final Gradient? gradient;
  final double height;
  final double borderRadius;

  const AppProgressBar({
    super.key,
    required this.value,
    this.color,
    this.backgroundColor,
    this.gradient,
    this.height = 8.0,
    this.borderRadius = AppConstants.borderRadiusSmall,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    final trackColor = backgroundColor ?? context.appColors.progressTrack;
    final fillColor = color ?? Theme.of(context).colorScheme.primary;
    final radius = BorderRadius.circular(borderRadius.r);

    if (gradient != null) {
      return ClipRRect(
        borderRadius: radius,
        child: Container(
          height: height.h,
          width: double.infinity,
          color: trackColor,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: clamped,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: radius,
              ),
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: LinearProgressIndicator(
        value: clamped,
        minHeight: height.h,
        backgroundColor: trackColor,
        valueColor: AlwaysStoppedAnimation<Color>(fillColor),
      ),
    );
  }
}
