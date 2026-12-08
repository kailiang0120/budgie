import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/constants/routes.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  /// Width reserved in the center for the docked `+` FAB.
  final double middleSpacing;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.middleSpacing = 52,
  });

  @override
  Widget build(BuildContext context) {
    final icons = [
      Icons.home_outlined,
      Icons.analytics_outlined,
      Icons.flag_outlined,
      Icons.settings_outlined,
    ];
    final activeIcons = [
      Icons.home_rounded,
      Icons.analytics_rounded,
      Icons.flag_rounded,
      Icons.settings_rounded,
    ];
    final labels = [
      'Home',
      'Analytics',
      'Goals',
      'Settings',
    ];
    final routes = [
      Routes.home,
      Routes.analytic,
      Routes.goals,
      Routes.settings,
    ];

    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final primaryColor = colorScheme.primary;
    final backgroundColor = appColors.navBarBackground;
    final borderColor = appColors.borderSubtle;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return SizedBox(
      height: (72.h + bottomInset),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _NavBarPainter(
                backgroundColor: backgroundColor,
                borderColor: borderColor,
              ),
            ),
          ),
          Positioned.fill(
            bottom: bottomInset,
            child: Padding(
              padding: EdgeInsets.only(top: 10.h, left: 6.w, right: 6.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _buildNavItem(
                      context,
                      0,
                      currentIndex == 0,
                      currentIndex == 0 ? activeIcons[0] : icons[0],
                      labels[0],
                      routes[0],
                      primaryColor,
                      appColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: _buildNavItem(
                      context,
                      1,
                      currentIndex == 1,
                      currentIndex == 1 ? activeIcons[1] : icons[1],
                      labels[1],
                      routes[1],
                      primaryColor,
                      appColors.textSecondary,
                    ),
                  ),
                  SizedBox(width: middleSpacing.w),
                  Expanded(
                    child: _buildNavItem(
                      context,
                      2,
                      currentIndex == 2,
                      currentIndex == 2 ? activeIcons[2] : icons[2],
                      labels[2],
                      routes[2],
                      primaryColor,
                      appColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: _buildNavItem(
                      context,
                      3,
                      currentIndex == 3,
                      currentIndex == 3 ? activeIcons[3] : icons[3],
                      labels[3],
                      routes[3],
                      primaryColor,
                      appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    int index,
    bool isSelected,
    IconData icon,
    String label,
    String route,
    Color primaryColor,
    Color mutedColor,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleNavigation(context, index, route),
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: AppConstants.animationDurationShort,
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999.r),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? primaryColor : mutedColor,
                  size: 22.sp,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 10.5.sp,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? primaryColor : mutedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleNavigation(BuildContext context, int targetIndex, String route) {
    if (currentIndex == targetIndex) {
      return;
    }
    onTap(targetIndex);
    Navigator.pushReplacementNamed(context, route);
  }
}

class _NavBarPainter extends CustomPainter {
  final Color backgroundColor;
  final Color borderColor;

  const _NavBarPainter({
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..isAntiAlias = true;

    final double notchRadius = 28.r;
    final double notchCenterX = size.width / 2;
    const double notchTop = 0;

    final path = Path()
      ..moveTo(0, notchTop)
      ..lineTo(notchCenterX - notchRadius - 12.w, notchTop)
      ..quadraticBezierTo(
        notchCenterX - notchRadius,
        notchTop,
        notchCenterX - notchRadius * 0.78,
        notchTop + notchRadius * 0.36,
      )
      ..arcToPoint(
        Offset(notchCenterX + notchRadius * 0.78, notchTop + notchRadius * 0.36),
        radius: Radius.circular(notchRadius),
        clockwise: false,
      )
      ..quadraticBezierTo(
        notchCenterX + notchRadius,
        notchTop,
        notchCenterX + notchRadius + 12.w,
        notchTop,
      )
      ..lineTo(size.width, notchTop)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, fillPaint);

    // Crisp hairline top edge along the bar and notch contour
    final topBorder = Path()
      ..moveTo(0, notchTop + 0.5)
      ..lineTo(notchCenterX - notchRadius - 12.w, notchTop + 0.5)
      ..quadraticBezierTo(
        notchCenterX - notchRadius,
        notchTop + 0.5,
        notchCenterX - notchRadius * 0.78,
        notchTop + notchRadius * 0.36 + 0.5,
      )
      ..arcToPoint(
        Offset(
          notchCenterX + notchRadius * 0.78,
          notchTop + notchRadius * 0.36 + 0.5,
        ),
        radius: Radius.circular(notchRadius),
        clockwise: false,
      )
      ..quadraticBezierTo(
        notchCenterX + notchRadius,
        notchTop + 0.5,
        notchCenterX + notchRadius + 12.w,
        notchTop + 0.5,
      )
      ..lineTo(size.width, notchTop + 0.5);

    canvas.drawPath(topBorder, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _NavBarPainter oldDelegate) =>
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.borderColor != borderColor;
}
