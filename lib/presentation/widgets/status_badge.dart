import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';

/// Shared pill badge for status, criticality, and summary tags.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final Color? borderColor;
  final IconData? icon;
  final bool compact;
  final Widget? trailing;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.borderColor,
    this.icon,
    this.compact = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBg = backgroundColor ??
        color.withAlpha((255 * AppConstants.opacityOverlay).toInt());

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal:
            (compact ? AppConstants.spacingSmall : AppConstants.spacingMedium)
                .w,
        vertical:
            (compact ? AppConstants.spacingXXSmall : AppConstants.spacingXSmall)
                .h,
      ),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(
          (compact
                  ? AppConstants.borderRadiusMedium
                  : AppConstants.borderRadiusLarge)
              .r,
        ),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: (compact
                      ? AppConstants.iconSizeSmall
                      : AppConstants.iconSizeMedium)
                  .sp,
              color: color,
            ),
            SizedBox(width: AppConstants.spacingXSmall.w),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: (compact
                        ? AppConstants.textSizeXSmall
                        : AppConstants.textSizeSmall)
                    .sp,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: AppConstants.spacingSmall.w),
            trailing!,
          ],
        ],
      ),
    );
  }
}
