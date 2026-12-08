import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;
import '../../domain/entities/financial_goal.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'custom_text_field.dart';
import 'goal_icon_selector.dart';
import 'submit_button.dart';

/// Dialog for creating or editing a financial goal.
class GoalFormDialog extends StatefulWidget {
  final FinancialGoal? goal;
  final String? initialTitle;
  final double? initialTargetAmount;
  final DateTime? initialDeadline;
  final GoalIcon? initialIcon;
  final Function(FinancialGoal) onSave;

  const GoalFormDialog({
    super.key,
    this.goal,
    this.initialTitle,
    this.initialTargetAmount,
    this.initialDeadline,
    this.initialIcon,
    required this.onSave,
  });

  @override
  State<GoalFormDialog> createState() => _GoalFormDialogState();
}

class _GoalFormDialogState extends State<GoalFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  late DateTime _deadline;
  late GoalIcon _selectedIcon;
  final _uuid = const Uuid();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.goal != null;

    if (_isEditing) {
      _titleController.text = widget.goal!.title;
      _amountController.text = widget.goal!.targetAmount.toString();
      _deadline = widget.goal!.deadline;
      _selectedIcon = widget.goal!.icon;
    } else {
      if (widget.initialTitle != null) {
        _titleController.text = widget.initialTitle!;
      }
      if (widget.initialTargetAmount != null) {
        final amount = widget.initialTargetAmount!;
        _amountController.text = amount % 1 == 0
            ? amount.toStringAsFixed(0)
            : amount.toStringAsFixed(2);
      }
      _deadline = widget.initialDeadline ??
          DateTime.now().add(const Duration(days: 90));
      _selectedIcon = widget.initialIcon ??
          GoalIcon(
            icon: Icons.savings,
            name: 'savings',
            color: AppTheme.secondaryColor,
          );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null && picked != _deadline) {
      setState(() {
        _deadline = picked;
      });
    }
  }

  void _saveGoal() {
    if (_formKey.currentState!.validate()) {
      final double amount = double.parse(_amountController.text);

      final FinancialGoal goal = FinancialGoal(
        id: _isEditing ? widget.goal!.id : _uuid.v4(),
        title: _titleController.text,
        targetAmount: amount,
        currentAmount: _isEditing ? widget.goal!.currentAmount : 0.0,
        deadline: _deadline,
        icon: _selectedIcon,
        isCompleted: _isEditing ? widget.goal!.isCompleted : false,
        createdAt: _isEditing ? widget.goal!.createdAt : DateTime.now(),
        updatedAt: DateTime.now(),
      );

      widget.onSave(goal);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final currency = di.sl.isRegistered<SettingsService>()
        ? di.sl<SettingsService>().currency
        : 'MYR';
    final currencySymbol = CurrencyFormatter.getCurrencySymbol(currency);

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLarge.w,
        vertical: AppConstants.spacingXXLarge.h,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(AppConstants.spacingXLarge.w),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36.r,
                      height: 36.r,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.flag_rounded,
                        size: 20.sp,
                        color: colorScheme.primary,
                      ),
                    ),
                    SizedBox(width: AppConstants.spacingMedium.w),
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit Goal' : 'New Goal',
                        style: TextStyle(
                          fontSize: AppConstants.textSizeXLarge.sp,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        size: AppConstants.iconSizeMedium.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppConstants.spacingLarge.h),
                GoalIconSelector(
                  initialIcon: _selectedIcon,
                  onIconSelected: (icon) {
                    setState(() {
                      _selectedIcon = icon;
                    });
                  },
                ),
                SizedBox(height: AppConstants.spacingLarge.h),
                CustomTextField(
                  controller: _titleController,
                  labelText: 'Goal Title',
                  hintText: 'e.g., Vacation',
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a title';
                    }
                    return null;
                  },
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                CustomTextField.currency(
                  controller: _amountController,
                  labelText: 'Target Amount',
                  hintText: 'e.g., 5000',
                  currencySymbol: currencySymbol,
                  isRequired: true,
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _selectDate(context),
                    borderRadius: BorderRadius.circular(14.r),
                    child: Ink(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingLarge.w,
                        vertical: AppConstants.spacingMedium.h,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.75),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 18.sp,
                            color: appColors.textSecondary,
                          ),
                          SizedBox(width: AppConstants.spacingMedium.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Deadline',
                                  style: TextStyle(
                                    fontSize: AppConstants.textSizeXSmall.sp,
                                    color: appColors.textSecondary,
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  DateFormat('dd MMM yyyy').format(_deadline),
                                  style: AppTheme.tabular(
                                    TextStyle(
                                      fontSize: AppConstants.textSizeLarge.sp,
                                      fontWeight: FontWeight.w500,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: appColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: AppConstants.spacingXLarge.h),
                Row(
                  children: [
                    Expanded(
                      child: SubmitButton.outlined(
                        text: 'Cancel',
                        color: appColors.textSecondary,
                        borderRadius: AppConstants.borderRadiusMedium,
                        height: 46.0,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    SizedBox(width: AppConstants.spacingMedium.w),
                    Expanded(
                      flex: 2,
                      child: SubmitButton(
                        text: _isEditing ? 'Update' : 'Create',
                        isLoading: false,
                        borderRadius: AppConstants.borderRadiusMedium,
                        height: 46.0,
                        onPressed: _saveGoal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Show the goal form dialog.
Future<void> showGoalFormDialog({
  required BuildContext context,
  FinancialGoal? goal,
  String? initialTitle,
  double? initialTargetAmount,
  DateTime? initialDeadline,
  GoalIcon? initialIcon,
  required Function(FinancialGoal) onSave,
}) async {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return GoalFormDialog(
        goal: goal,
        initialTitle: initialTitle,
        initialTargetAmount: initialTargetAmount,
        initialDeadline: initialDeadline,
        initialIcon: initialIcon,
        onSave: onSave,
      );
    },
  );
}
