import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// Unified fintech date + time selector row with single seamless border and compact "Now" action.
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
    final effectiveDateFormat = dateFormat ?? DateFormat('dd MMM yyyy');
    final effectiveTimeFormat = timeFormat ?? DateFormat('HH:mm');
    final radius = BorderRadius.circular(AppConstants.borderRadiusMedium.r);

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48.h,
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: radius,
              border: Border.all(color: appColors.borderSubtle, width: 1),
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _pickDate(context, effectiveThemeColor),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12.w),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                color: effectiveThemeColor,
                                size: 17.sp,
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  effectiveDateFormat.format(dateTime),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: AppTheme.tabularFigures,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24.h,
                    color: appColors.borderSubtle,
                  ),
                  Expanded(
                    flex: 2,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _pickTime(context, effectiveThemeColor),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12.w),
                          child: Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                color: effectiveThemeColor,
                                size: 17.sp,
                              ),
                              SizedBox(width: 6.w),
                              Expanded(
                                child: Text(
                                  effectiveTimeFormat.format(dateTime),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: AppTheme.tabularFigures,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showCurrentTimeButton) ...[
          SizedBox(width: 8.w),
          Material(
            color: effectiveThemeColor.withValues(alpha: 0.12),
            borderRadius: radius,
            child: InkWell(
              onTap: onCurrentTimePressed,
              borderRadius: radius,
              child: Container(
                height: 48.h,
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: effectiveThemeColor.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Now',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: effectiveThemeColor,
                  ),
                ),
              ),
            ),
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
