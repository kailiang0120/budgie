import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// Groups related [SettingTile] items into a crisp fintech card with hairline dividers.
class SettingsSection extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final EdgeInsetsGeometry? margin;

  const SettingsSection({
    super.key,
    this.title,
    required this.children,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Padding(
      padding: margin ??
          EdgeInsets.symmetric(
            horizontal: AppConstants.spacingLarge.w,
            vertical: 8.h,
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null && title!.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(left: 4.w, bottom: 8.h),
              child: Text(
                title!.toUpperCase(),
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                  color: appColors.textSecondary,
                ),
              ),
            ),
          ],
          Container(
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusLarge.r),
              border: Border.all(color: appColors.borderSubtle, width: 1),
            ),
            child: ClipRRect(
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusLarge.r),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    children[i],
                    if (i < children.length - 1)
                      Divider(
                        height: 1,
                        thickness: 0.75,
                        indent: 62.w,
                        endIndent: AppConstants.spacingLarge.w,
                        color: appColors.borderSubtle.withValues(alpha: 0.75),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable fintech setting row widget, standalone card or grouped inside [SettingsSection].
class SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;
  final Color? iconBackgroundColor;
  final Color? iconColor;
  final bool isGrouped;

  const SettingTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.iconBackgroundColor,
    this.iconColor,
    this.isGrouped = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    final effectiveIconColor = iconColor ?? colorScheme.primary;
    final effectiveIconBackgroundColor =
        iconBackgroundColor ?? effectiveIconColor.withValues(alpha: 0.12);

    final row = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: isGrouped
            ? null
            : BorderRadius.circular(AppConstants.borderRadiusLarge.r),
        child: Opacity(
          opacity: enabled ? 1.0 : AppConstants.opacityDisabled,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.spacingLarge.w,
              vertical: 13.h,
            ),
            child: Row(
              children: [
                Container(
                  width: 36.r,
                  height: 36.r,
                  decoration: BoxDecoration(
                    color: effectiveIconBackgroundColor,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    icon,
                    color: effectiveIconColor,
                    size: 19.sp,
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontWeight: FontWeight.w600,
                          fontSize: 15.sp,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        SizedBox(height: 2.h),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.5.sp,
                            height: 1.35,
                            color: appColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: AppConstants.spacingSmall.w),
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20.sp,
                      color: appColors.textMuted,
                    ),
              ],
            ),
          ),
        ),
      ),
    );

    if (isGrouped) {
      return row;
    }

    return Container(
      margin: EdgeInsets.only(
        bottom: AppConstants.spacingSmall.h,
        left: AppConstants.spacingLarge.w,
        right: AppConstants.spacingLarge.w,
      ),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge.r),
        border: Border.all(color: appColors.borderSubtle, width: 1),
      ),
      child: row,
    );
  }
}

/// Specialized [SettingTile] with an inline switch control.
class SwitchSettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;
  final Color? iconBackgroundColor;
  final Color? iconColor;
  final VoidCallback? onTap;
  final bool isGrouped;

  const SwitchSettingTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.iconBackgroundColor,
    this.iconColor,
    this.onTap,
    this.isGrouped = false,
  });

  @override
  Widget build(BuildContext context) {
    return SettingTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      enabled: enabled,
      iconBackgroundColor: iconBackgroundColor,
      iconColor: iconColor,
      isGrouped: isGrouped,
      onTap: onTap ?? () => onChanged(!value),
      trailing: Switch(
        value: value,
        onChanged: enabled ? onChanged : null,
        activeThumbColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

/// Specialized [SettingTile] opening a bottom-sheet picker.
class DropdownSettingTile<T> extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final T value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T) itemLabelBuilder;
  final String Function(T)? selectedLabelBuilder;
  final bool enabled;
  final bool isGrouped;

  const DropdownSettingTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.itemLabelBuilder,
    this.selectedLabelBuilder,
    this.enabled = true,
    this.isGrouped = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;

    return SettingTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      enabled: enabled,
      isGrouped: isGrouped,
      onTap: enabled ? () => _showDropdownMenu(context) : null,
      trailing: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: colorScheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.2),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 130.w),
              child: Text(
                (selectedLabelBuilder ?? itemLabelBuilder)(value),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.primary,
                ),
              ),
            ),
            SizedBox(width: 4.w),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16.sp,
              color: appColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDropdownMenu(BuildContext context) async {
    final result = await showModalBottomSheet<T>(
      context: context,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        final appColors = context.appColors;

        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppConstants.spacingXLarge.w,
                  4.h,
                  AppConstants.spacingXLarge.w,
                  AppConstants.spacingMedium.h,
                ),
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Divider(height: 1, color: appColors.borderSubtle),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingLarge.w,
                    vertical: AppConstants.spacingMedium.h,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => SizedBox(height: 6.h),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isSelected = value == item;
                    return Material(
                      color: isSelected
                          ? colorScheme.primary.withValues(alpha: 0.10)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12.r),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12.r),
                        onTap: () => Navigator.of(context).pop(item),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 12.h,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: isSelected
                                  ? colorScheme.primary.withValues(alpha: 0.35)
                                  : appColors.borderSubtle.withValues(alpha: 0.6),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  itemLabelBuilder(item),
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 14.5.sp,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 20.sp,
                                  color: colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (result != null) {
      onChanged(result);
    }
  }
}
