import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// Shared fintech pill badge for status, criticality, and summary tags.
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
    final effectiveBg = backgroundColor ?? color.withValues(alpha: 0.12);
    final effectiveBorder = borderColor ??
        (backgroundColor == null ? color.withValues(alpha: 0.24) : null);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (compact ? 8.0 : 10.0).w,
        vertical: (compact ? 3.0 : 5.0).h,
      ),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(999.r),
        border: effectiveBorder != null
            ? Border.all(color: effectiveBorder, width: 0.8)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: (compact ? 12.0 : 14.0).sp,
              color: color,
            ),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: (compact ? 11.0 : 12.0).sp,
                fontWeight: FontWeight.w600,
                fontFeatures: AppTheme.tabularFigures,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: AppConstants.spacingXSmall.w),
            trailing!,
          ],
        ],
      ),
    );
  }
}
