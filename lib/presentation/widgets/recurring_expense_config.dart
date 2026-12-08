import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/recurring_expense.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import 'custom_card.dart';
import 'custom_dropdown_field.dart';
import 'submit_button.dart';

/// Clean fintech configuration card for recurring expense schedules.
class RecurringExpenseConfig extends StatefulWidget {
  final RecurringFrequency initialFrequency;
  final int? initialDayOfMonth;
  final DayOfWeek? initialDayOfWeek;
  final DateTime? initialEndDate;
  final ValueChanged<RecurringFrequency> onFrequencyChanged;
  final ValueChanged<int?> onDayOfMonthChanged;
  final ValueChanged<DayOfWeek?> onDayOfWeekChanged;
  final ValueChanged<DateTime?> onEndDateChanged;

  const RecurringExpenseConfig({
    super.key,
    required this.initialFrequency,
    this.initialDayOfMonth,
    this.initialDayOfWeek,
    this.initialEndDate,
    required this.onFrequencyChanged,
    required this.onDayOfMonthChanged,
    required this.onDayOfWeekChanged,
    required this.onEndDateChanged,
  });

  @override
  State<RecurringExpenseConfig> createState() => _RecurringExpenseConfigState();
}

class _RecurringExpenseConfigState extends State<RecurringExpenseConfig> {
  late RecurringFrequency _selectedFrequency;
  int? _selectedDayOfMonth;
  DayOfWeek? _selectedDayOfWeek;
  DateTime? _selectedEndDate;

  @override
  void initState() {
    super.initState();
    _selectedFrequency = widget.initialFrequency;
    _selectedDayOfMonth = widget.initialDayOfMonth;
    _selectedDayOfWeek = widget.initialDayOfWeek;
    _selectedEndDate = widget.initialEndDate;

    if (_selectedFrequency == RecurringFrequency.weekly &&
        _selectedDayOfWeek == null) {
      _selectedDayOfWeek = DayOfWeek.monday;
      widget.onDayOfWeekChanged(_selectedDayOfWeek);
    }

    if (_selectedFrequency == RecurringFrequency.monthly &&
        _selectedDayOfMonth == null) {
      _selectedDayOfMonth = 1;
      widget.onDayOfMonthChanged(_selectedDayOfMonth);
    }
  }

  void _selectFrequency(RecurringFrequency frequency) {
    setState(() {
      _selectedFrequency = frequency;
      if (frequency != RecurringFrequency.monthly) {
        _selectedDayOfMonth = null;
        widget.onDayOfMonthChanged(null);
      }
      if (frequency != RecurringFrequency.weekly) {
        _selectedDayOfWeek = null;
        widget.onDayOfWeekChanged(null);
      } else {
        _selectedDayOfWeek ??= DayOfWeek.monday;
        widget.onDayOfWeekChanged(_selectedDayOfWeek);
      }
      if (frequency == RecurringFrequency.monthly &&
          _selectedDayOfMonth == null) {
        _selectedDayOfMonth = 1;
        widget.onDayOfMonthChanged(_selectedDayOfMonth);
      }
    });
    widget.onFrequencyChanged(frequency);
  }

  Future<void> _pickEndDate(BuildContext context) async {
    final now = DateTime.now();
    final initial =
        _selectedEndDate ?? now.add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedEndDate = picked;
      });
      widget.onEndDateChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return CustomCard.withTitle(
      title: 'Recurring Schedule',
      icon: Icons.repeat_rounded,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(3.w),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.55 : 0.7,
              ),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [RecurringFrequency.weekly, RecurringFrequency.monthly]
                  .map((frequency) {
                final isSelected = _selectedFrequency == frequency;
                return Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _selectFrequency(frequency),
                      borderRadius: BorderRadius.circular(9.r),
                      child: AnimatedContainer(
                        duration: AppConstants.animationDurationShort,
                        padding: EdgeInsets.symmetric(vertical: 9.h),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.cardColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9.r),
                          border: isSelected
                              ? Border.all(
                                  color: appColors.borderSubtle,
                                  width: 0.8,
                                )
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          frequency.displayName,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13.5.sp,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? colorScheme.primary
                                : appColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          if (_selectedFrequency == RecurringFrequency.weekly)
            CustomDropdownField<String>(
              value:
                  _selectedDayOfWeek?.displayName ?? AppConstants.daysOfWeek.first,
              items: AppConstants.daysOfWeek,
              labelText: 'Day of Week',
              onChanged: (value) {
                if (value != null) {
                  final dayOfWeek = _getDayOfWeekFromDisplayName(value);
                  setState(() {
                    _selectedDayOfWeek = dayOfWeek;
                  });
                  widget.onDayOfWeekChanged(dayOfWeek);
                }
              },
              itemLabelBuilder: (item) => item,
              prefixIcon: Icons.today_rounded,
            ),
          if (_selectedFrequency == RecurringFrequency.monthly)
            CustomDropdownField<String>(
              value: _selectedDayOfMonth?.toString() ?? '1',
              items: AppConstants.getDaysOfMonth(),
              labelText: 'Day of Month',
              onChanged: (value) {
                if (value != null) {
                  final dayOfMonth = int.tryParse(value);
                  setState(() {
                    _selectedDayOfMonth = dayOfMonth;
                  });
                  widget.onDayOfMonthChanged(dayOfMonth);
                }
              },
              itemLabelBuilder: (item) => item,
              prefixIcon: Icons.calendar_today_rounded,
            ),
          SizedBox(height: AppConstants.spacingLarge.h),
          Text(
            'End Date (Optional)',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
              color: appColors.textSecondary,
            ),
          ),
          SizedBox(height: 8.h),
          if (_selectedEndDate != null)
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _pickEndDate(context),
                      borderRadius: BorderRadius.circular(12.r),
                      child: Container(
                        height: 44.h,
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: appColors.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.event_rounded,
                              size: 17.sp,
                              color: colorScheme.primary,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              DateFormat('dd MMM yyyy')
                                  .format(_selectedEndDate!),
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 14.sp,
                                fontFeatures: AppTheme.tabularFigures,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _selectedEndDate = null;
                    });
                    widget.onEndDateChanged(null);
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    size: 19.sp,
                    color: colorScheme.error,
                  ),
                  tooltip: 'Remove End Date',
                ),
              ],
            )
          else
            SubmitButton.tonal(
              text: 'Set End Date',
              icon: Icons.date_range_rounded,
              height: 44,
              onPressed: () {
                final defaultEnd =
                    DateTime.now().add(const Duration(days: 30));
                setState(() {
                  _selectedEndDate = defaultEnd;
                });
                widget.onEndDateChanged(defaultEnd);
              },
            ),
        ],
      ),
    );
  }

  DayOfWeek? _getDayOfWeekFromDisplayName(String name) {
    final index = AppConstants.daysOfWeek.indexOf(name);
    if (index >= 0) {
      return DayOfWeek.values[index];
    }
    return null;
  }
}
