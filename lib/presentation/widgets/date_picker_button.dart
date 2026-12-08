// ignore_for_file: use_build_context_synchronously

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../shared/models/date_filter_mode.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import 'custom_card.dart';

export '../shared/models/date_filter_mode.dart';

/// Compact fintech date filter bar with segmented Day/Month/Year control and `< Date >` stepper.
class DatePickerButton extends StatelessWidget {
  final DateTime date;
  final Color? themeColor;
  final String? prefix;
  final Function(DateTime) onDateChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool showDaySelection;
  final DateFilterMode? filterMode;
  final Function(DateFilterMode)? onFilterModeChanged;
  final bool showFilterModeSelector;
  final double? width;

  const DatePickerButton({
    super.key,
    required this.date,
    required this.onDateChanged,
    this.themeColor,
    this.prefix,
    this.firstDate,
    this.lastDate,
    this.showDaySelection = false,
    this.filterMode,
    this.onFilterModeChanged,
    this.showFilterModeSelector = true,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final effectiveThemeColor = themeColor ?? colorScheme.primary;
    final effectiveFirstDate = firstDate ?? DateTime(2020);
    final effectiveLastDate = lastDate ?? DateTime(2100);
    final effectiveFilterMode = filterMode ?? DateFilterMode.month;
    final showSegmentedControl = showFilterModeSelector &&
        filterMode != null &&
        onFilterModeChanged != null;

    final prevDate = _stepDate(date, effectiveFilterMode, -1);
    final nextDate = _stepDate(date, effectiveFilterMode, 1);
    final canGoPrev = !prevDate.isBefore(
      DateTime(effectiveFirstDate.year, effectiveFirstDate.month, 1),
    );
    final canGoNext = !nextDate.isAfter(
      DateTime(effectiveLastDate.year, effectiveLastDate.month, 31),
    );

    return CustomCard(
      width: width,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(10.w),
      borderRadius: AppConstants.borderRadiusLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showSegmentedControl) ...[
            Container(
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest
                    .withValues(alpha: theme.brightness == Brightness.dark ? 0.55 : 0.7),
                borderRadius: BorderRadius.circular(11.r),
              ),
              child: Row(
                children: DateFilterMode.values.map((mode) {
                  final isSelected = mode == effectiveFilterMode;
                  return Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onFilterModeChanged!(mode),
                        borderRadius: BorderRadius.circular(9.r),
                        child: AnimatedContainer(
                          duration: AppConstants.animationDurationShort,
                          curve: Curves.easeOutCubic,
                          padding: EdgeInsets.symmetric(vertical: 7.h),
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
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _getIconForMode(mode),
                                size: 14.sp,
                                color: isSelected
                                    ? effectiveThemeColor
                                    : appColors.textSecondary,
                              ),
                              SizedBox(width: 5.w),
                              Text(
                                _getModeDisplayName(mode),
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 12.5.sp,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? colorScheme.onSurface
                                      : appColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 8.h),
          ],
          Container(
            height: 40.h,
            decoration: BoxDecoration(
              color: effectiveThemeColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(11.r),
              border: Border.all(
                color: effectiveThemeColor.withValues(alpha: 0.16),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                _StepArrowButton(
                  icon: Icons.chevron_left_rounded,
                  enabled: canGoPrev,
                  color: effectiveThemeColor,
                  mutedColor: appColors.textMuted,
                  onTap: () => onDateChanged(prevDate),
                ),
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showDatePicker(
                        context,
                        effectiveThemeColor,
                        effectiveFirstDate,
                        effectiveLastDate,
                        effectiveFilterMode,
                      ),
                      borderRadius: BorderRadius.circular(8.r),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 14.sp,
                              color: effectiveThemeColor,
                            ),
                            SizedBox(width: 7.w),
                            Flexible(
                              child: Text(
                                _getFormattedDate(effectiveFilterMode),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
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
                _StepArrowButton(
                  icon: Icons.chevron_right_rounded,
                  enabled: canGoNext,
                  color: effectiveThemeColor,
                  mutedColor: appColors.textMuted,
                  onTap: () => onDateChanged(nextDate),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  DateTime _stepDate(DateTime base, DateFilterMode mode, int delta) {
    switch (mode) {
      case DateFilterMode.day:
        return DateTime(base.year, base.month, base.day + delta);
      case DateFilterMode.month:
        final targetMonthStart = DateTime(base.year, base.month + delta, 1);
        final maxDay =
            DateUtils.getDaysInMonth(targetMonthStart.year, targetMonthStart.month);
        return DateTime(
          targetMonthStart.year,
          targetMonthStart.month,
          base.day.clamp(1, maxDay),
        );
      case DateFilterMode.year:
        final targetYear = base.year + delta;
        final maxDay = DateUtils.getDaysInMonth(targetYear, base.month);
        return DateTime(targetYear, base.month, base.day.clamp(1, maxDay));
    }
  }

  IconData _getIconForMode(DateFilterMode mode) {
    switch (mode) {
      case DateFilterMode.day:
        return Icons.today_rounded;
      case DateFilterMode.month:
        return Icons.calendar_view_month_rounded;
      case DateFilterMode.year:
        return Icons.date_range_rounded;
    }
  }

  String _getModeDisplayName(DateFilterMode mode) {
    switch (mode) {
      case DateFilterMode.day:
        return 'Day';
      case DateFilterMode.month:
        return 'Month';
      case DateFilterMode.year:
        return 'Year';
    }
  }

  String _getFormattedDate(DateFilterMode filterMode) {
    switch (filterMode) {
      case DateFilterMode.day:
        return '${date.day.toString().padLeft(2, '0')} ${_getMonthName(date.month)} ${date.year}';
      case DateFilterMode.month:
        return '${_getMonthName(date.month)} ${date.year}';
      case DateFilterMode.year:
        return '${date.year}';
    }
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }

  Future<void> _showDatePicker(
    BuildContext context,
    Color themeColor,
    DateTime firstDate,
    DateTime lastDate,
    DateFilterMode filterMode,
  ) async {
    try {
      DateTime? selectedDate;

      switch (filterMode) {
        case DateFilterMode.day:
          selectedDate = await showDatePicker(
            context: context,
            initialDate: date,
            firstDate: firstDate,
            lastDate: lastDate,
            builder: (context, child) {
              return Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: Theme.of(context).colorScheme.copyWith(
                        primary: themeColor,
                      ),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
          break;

        case DateFilterMode.month:
          selectedDate = await _showMonthYearPicker(
            context,
            themeColor,
            firstDate,
            lastDate,
          );
          break;

        case DateFilterMode.year:
          selectedDate = await _showYearPicker(
            context,
            themeColor,
            firstDate,
            lastDate,
          );
          break;
      }

      if (selectedDate != null && selectedDate != date) {
        onDateChanged(selectedDate);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('date_picker_button: Diagnostic output redacted');
      }
    }
  }

  Future<DateTime?> _showMonthYearPicker(
    BuildContext context,
    Color themeColor,
    DateTime firstDate,
    DateTime lastDate,
  ) async {
    return await showDialog<DateTime>(
      context: context,
      builder: (BuildContext context) {
        return _MonthYearPickerDialog(
          initialDate: date,
          firstDate: firstDate,
          lastDate: lastDate,
          themeColor: themeColor,
        );
      },
    );
  }

  Future<DateTime?> _showYearPicker(
    BuildContext context,
    Color themeColor,
    DateTime firstDate,
    DateTime lastDate,
  ) async {
    return await showDialog<DateTime>(
      context: context,
      builder: (BuildContext context) {
        return _YearPickerDialog(
          initialDate: date,
          firstDate: firstDate,
          lastDate: lastDate,
          themeColor: themeColor,
        );
      },
    );
  }
}

class _StepArrowButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final Color color;
  final Color mutedColor;
  final VoidCallback onTap;

  const _StepArrowButton({
    required this.icon,
    required this.enabled,
    required this.color,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10.r),
        child: SizedBox(
          width: 40.w,
          height: 40.h,
          child: Icon(
            icon,
            size: 20.sp,
            color: enabled ? color : mutedColor.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _MonthYearPickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final Color themeColor;

  const _MonthYearPickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.themeColor,
  });

  @override
  _MonthYearPickerDialogState createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _selectedYear;
  late int _selectedMonth;

  final List<String> _months = const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialDate.year;
    _selectedMonth = widget.initialDate.month;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final canPrevYear = _selectedYear > widget.firstDate.year;
    final canNextYear = _selectedYear < widget.lastDate.year;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed:
                      canPrevYear ? () => setState(() => _selectedYear--) : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  '$_selectedYear',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                    color: widget.themeColor,
                  ),
                ),
                IconButton(
                  onPressed:
                      canNextYear ? () => setState(() => _selectedYear++) : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8.h,
                crossAxisSpacing: 8.w,
                childAspectRatio: 1.8,
              ),
              itemCount: _months.length,
              itemBuilder: (context, index) {
                final month = index + 1;
                final isSelected = month == _selectedMonth;
                return Material(
                  color: isSelected
                      ? widget.themeColor
                      : widget.themeColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10.r),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10.r),
                    onTap: () => setState(() => _selectedMonth = month),
                    child: Center(
                      child: Text(
                        _months[index],
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.5.sp,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected
                              ? colorScheme.onPrimary
                              : colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 18.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    AppConstants.cancelButtonText,
                    style: TextStyle(color: appColors.textSecondary),
                  ),
                ),
                SizedBox(width: 8.w),
                ElevatedButton(
                  onPressed: () => Navigator.pop(
                    context,
                    DateTime(_selectedYear, _selectedMonth),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.themeColor,
                    foregroundColor: colorScheme.onPrimary,
                    padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
                  ),
                  child: const Text(AppConstants.confirmButtonText),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _YearPickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final Color themeColor;

  const _YearPickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.themeColor,
  });

  @override
  _YearPickerDialogState createState() => _YearPickerDialogState();
}

class _YearPickerDialogState extends State<_YearPickerDialog> {
  late int _selectedYear;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialDate.year;
    final yearIndex = _selectedYear - widget.firstDate.year;
    _scrollController = ScrollController(
      initialScrollOffset: (yearIndex * 48.0).clamp(0.0, double.infinity),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final availableYears = List<int>.generate(
      widget.lastDate.year - widget.firstDate.year + 1,
      (index) => widget.firstDate.year + index,
    );

    return AlertDialog(
      title: Text(
        'Select Year',
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          color: widget.themeColor,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: SizedBox(
        width: 220.w,
        height: 280.h,
        child: ListView.separated(
          controller: _scrollController,
          itemCount: availableYears.length,
          separatorBuilder: (_, __) => SizedBox(height: 6.h),
          itemBuilder: (context, index) {
            final year = availableYears[index];
            final isSelected = year == _selectedYear;
            return Material(
              color: isSelected
                  ? widget.themeColor.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10.r),
              child: InkWell(
                borderRadius: BorderRadius.circular(10.r),
                onTap: () => setState(() => _selectedYear = year),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 11.h),
                  child: Text(
                    year.toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 16.sp,
                      fontFeatures: AppTheme.tabularFigures,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? widget.themeColor : null,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            AppConstants.cancelButtonText,
            style: TextStyle(color: context.appColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(DateTime(_selectedYear, 1, 1)),
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.themeColor,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
          ),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
