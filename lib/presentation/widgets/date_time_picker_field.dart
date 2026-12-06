import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import 'submit_button.dart';

/// Date and time picker field widget - Responsive Design.
class DateTimePickerField extends StatelessWidget {
  final DateTime dateTime;
  final Function(DateTime) onDateChanged;
  final Function(DateTime) onTimeChanged;
  final Function() onCurrentTimePressed;
  final Color? themeColor;
  final DateFormat? dateFormat;
  final DateFormat? timeFormat;
  final bool showCurrentTimeButton;

  const DateTimePickerField({
    super.key,
    required this.dateTime,
    required this.onDateChanged,
    required this.onTimeChanged,
    required this.onCurrentTimePressed,
    this.themeColor,
    this.dateFormat,
    this.timeFormat,
    this.showCurrentTimeButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final effectiveThemeColor = themeColor ?? colorScheme.primary;
    final effectiveDateFormat =
        dateFormat ?? DateFormat(AppConstants.dateFormat);
    final effectiveTimeFormat =
        timeFormat ?? DateFormat(AppConstants.timeFormat);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _pickDate(context, effectiveThemeColor),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMedium.w,
                    vertical: AppConstants.spacingMedium.h,
                  ),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    border: Border.all(color: appColors.borderSubtle),
                    borderRadius: BorderRadius.only(
                      topLeft:
                          Radius.circular(AppConstants.borderRadiusMedium.r),
                      bottomLeft:
                          Radius.circular(AppConstants.borderRadiusMedium.r),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today,
                          color: effectiveThemeColor,
                          size: AppConstants.iconSizeMedium.sp),
                      SizedBox(width: AppConstants.spacingSmall.w),
                      Flexible(
                        child: Text(
                          effectiveDateFormat.format(dateTime),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: AppConstants.textSizeMedium.sp,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              width: 1.w,
              height: AppConstants.componentHeightStandard.h * 0.8,
              color: appColors.borderSubtle,
            ),
            Expanded(
              child: InkWell(
                onTap: () => _pickTime(context, effectiveThemeColor),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMedium.w,
                    vertical: AppConstants.spacingMedium.h,
                  ),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    border: Border.all(color: appColors.borderSubtle),
                    borderRadius: BorderRadius.only(
                      topRight:
                          Radius.circular(AppConstants.borderRadiusMedium.r),
                      bottomRight:
                          Radius.circular(AppConstants.borderRadiusMedium.r),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time,
                          color: effectiveThemeColor,
                          size: AppConstants.iconSizeMedium.sp),
                      SizedBox(width: AppConstants.spacingSmall.w),
                      Flexible(
                        child: Text(
                          effectiveTimeFormat.format(dateTime),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: AppConstants.textSizeMedium.sp,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (showCurrentTimeButton) ...[
          SizedBox(height: AppConstants.spacingSmall.h),
          SubmitButton(
            text: AppConstants.currentTimeButtonText,
            icon: Icons.access_time,
            isLoading: false,
            color: effectiveThemeColor,
            borderRadius: AppConstants.borderRadiusMedium,
            height: AppConstants.componentHeightStandard,
            onPressed: onCurrentTimePressed,
          ),
        ],
      ],
    );
  }

  Future<void> _pickDate(BuildContext context, Color themeColor) async {
    final date = await showDatePicker(
      context: context,
      initialDate: dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: themeColor,
                ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) {
      onDateChanged(DateTime(
        date.year,
        date.month,
        date.day,
        dateTime.hour,
        dateTime.minute,
        dateTime.second,
      ));
    }
  }

  Future<void> _pickTime(BuildContext context, Color themeColor) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(dateTime),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: themeColor,
                ),
          ),
          child: child!,
        );
      },
    );
    if (time != null) {
      onTimeChanged(DateTime(
        dateTime.year,
        dateTime.month,
        dateTime.day,
        time.hour,
        time.minute,
      ));
    }
  }
}
