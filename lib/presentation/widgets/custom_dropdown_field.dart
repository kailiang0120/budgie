import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

class CustomDropdownField<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final String labelText;
  final Function(T?) onChanged;
  final String Function(T) itemLabelBuilder;
  final IconData? prefixIcon;
  final bool isRequired;
  final String? Function(T?)? validator;
  final double borderRadius;

  const CustomDropdownField({
    super.key,
    required this.value,
    required this.items,
    required this.labelText,
    required this.onChanged,
    required this.itemLabelBuilder,
    this.prefixIcon,
    this.isRequired = false,
    this.validator,
    this.borderRadius = AppConstants.borderRadiusMedium,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: isRequired ? '$labelText *' : labelText,
        prefixIcon: prefixIcon != null
            ? Icon(
                prefixIcon,
                size: 18.sp,
                color: appColors.textSecondary,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius.r),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius.r),
          borderSide: BorderSide(color: appColors.borderSubtle, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius.r),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius.r),
          borderSide: BorderSide(color: colorScheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius.r),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
        filled: true,
        fillColor: theme.cardColor,
        labelStyle: TextStyle(
          color: appColors.textSecondary,
          fontSize: 13.5.sp,
          fontFamily: AppTheme.fontFamily,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppConstants.spacingLarge.w,
          vertical: 14.h,
        ),
      ),
      items: items.map((T item) {
        return DropdownMenuItem<T>(
          value: item,
          child: Text(
            itemLabelBuilder(item),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 15.sp,
              color: colorScheme.onSurface,
            ),
          ),
        );
      }).toList(),
      onChanged: onChanged,
      validator: validator,
      style: TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 15.sp,
        color: colorScheme.onSurface,
      ),
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 20.sp,
        color: appColors.textSecondary,
      ),
      dropdownColor: theme.cardColor,
      borderRadius: BorderRadius.circular(borderRadius.r),
    );
  }
}
