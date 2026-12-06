import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/financial_goal.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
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
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge.r),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: AppConstants.containerPaddingLarge,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Edit Goal' : 'Create New Goal',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeXLarge.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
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
                  hintText: 'e.g., New Car, Vacation, etc.',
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
                  currencySymbol: 'MYR',
                  isRequired: true,
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                InkWell(
                  onTap: () => _selectDate(context),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Deadline',
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      DateFormat('dd MMM yyyy').format(_deadline),
                    ),
                  ),
                ),
                SizedBox(height: AppConstants.spacingLarge.h),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                            vertical: AppConstants.spacingMedium.h,
                          ),
                        ),
                        child: Text(
                          'CANCEL',
                          style: TextStyle(
                            fontSize: AppConstants.textSizeMedium.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: AppConstants.spacingMedium.w),
                    Expanded(
                      flex: 2,
                      child: SubmitButton(
                        text: _isEditing ? 'UPDATE' : 'CREATE',
                        isLoading: false,
                        borderRadius: AppConstants.borderRadiusLarge,
                        height: AppConstants.componentHeightStandard,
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
