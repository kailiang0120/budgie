import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/routes.dart';
import '../../domain/entities/expense.dart';
import '../../domain/entities/recurring_expense.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/category_manager.dart';
import '../utils/currency_formatter.dart';
import '../utils/dialog_utils.dart';
import '../utils/snackbar_utils.dart';
import '../viewmodels/budget_viewmodel.dart';
import '../viewmodels/expenses_viewmodel.dart';

class ExpenseCard extends StatefulWidget {
  final Expense expense;
  final VoidCallback? onExpenseUpdated;

  const ExpenseCard({
    super.key,
    required this.expense,
    this.onExpenseUpdated,
  });

  @override
  State<ExpenseCard> createState() => _ExpenseCardState();
}

class _ExpenseCardState extends State<ExpenseCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  bool _isSwipeOpened = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppConstants.animationDurationMedium,
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.34, 0),
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _navigateToEdit() async {
    _closeSwipe();
    final result = await Navigator.pushNamed(
      context,
      Routes.editExpense,
      arguments: widget.expense,
    );

    if (result == true && widget.onExpenseUpdated != null) {
      widget.onExpenseUpdated!();

      if (!mounted) return;

      final budgetVM = Provider.of<BudgetViewModel>(context, listen: false);
      final monthId =
          '${widget.expense.date.year}-${widget.expense.date.month.toString().padLeft(2, '0')}';

      Future.delayed(AppConstants.animationDurationMedium, () {
        if (mounted) {
          budgetVM.refreshBudget(monthId);
        }
      });
    }
  }

  Future<void> _showDeleteConfirmation() async {
    _closeSwipe();
    final confirmed = await DialogUtils.showDeleteConfirmation(
      context,
      title: 'Delete Expense',
      content: 'Delete this expense? This cannot be undone.',
    );
    if (confirmed && mounted) {
      _deleteExpense();
    }
  }

  void _deleteExpense() async {
    try {
      final viewModel = Provider.of<ExpensesViewModel>(context, listen: false);
      final budgetVM = Provider.of<BudgetViewModel>(context, listen: false);
      final monthId =
          '${widget.expense.date.year}-${widget.expense.date.month.toString().padLeft(2, '0')}';

      await viewModel.deleteExpense(widget.expense.id, widget.expense.date);
      await viewModel.refreshData();

      if (widget.onExpenseUpdated != null) {
        widget.onExpenseUpdated!();
      }

      if (mounted) {
        Future.delayed(AppConstants.animationDurationMedium, () {
          if (mounted) {
            budgetVM.refreshBudget(monthId);
          }
        });

        SnackbarUtils.showError(
          context,
          AppConstants.expenseDeletedMessage,
          duration: const Duration(seconds: 2),
          floating: false,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Error deleting expense: $e',
          duration: const Duration(seconds: 3),
          floating: false,
        );
      }
    }
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    final sensitivity = 8.0.w;

    if (details.delta.dx < -sensitivity && !_isSwipeOpened) {
      setState(() {
        _isSwipeOpened = true;
      });
      _animationController.forward();
    } else if (details.delta.dx > sensitivity && _isSwipeOpened) {
      _closeSwipe();
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (details.primaryVelocity != null &&
        details.primaryVelocity! > 100 &&
        _isSwipeOpened) {
      _closeSwipe();
    }
  }

  void _closeSwipe() {
    if (_isSwipeOpened) {
      setState(() {
        _isSwipeOpened = false;
      });
      _animationController.reverse();
    }
  }

  String _paymentMethodLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.card:
        return 'Card';
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.eWallet:
        return 'E-Wallet';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.other:
        return 'Other';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final expense = widget.expense;
    final category = expense.category;
    final categoryColor = CategoryManager.getColor(category);
    final categoryIcon = CategoryManager.getIcon(category);
    final categoryName = CategoryManager.getName(category);

    final primaryTitle =
        expense.remark.trim().isNotEmpty ? expense.remark.trim() : categoryName;

    final formattedDate = DateFormat('d MMM').format(expense.date);
    final formattedAmount =
        CurrencyFormatter.formatAmount(expense.amount, expense.currency);

    final bool isRecurring = expense.isRecurring;
    final RecurringFrequency? frequency =
        isRecurring ? expense.recurringDetails?.frequency : null;

    final radius = BorderRadius.circular(AppConstants.borderRadiusLarge.r);

    return GestureDetector(
      onTap: _navigateToEdit,
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.55 : 0.75,
                  ),
                  borderRadius: radius,
                  border: Border.all(color: appColors.borderSubtle, width: 1),
                ),
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.only(right: 14.w),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildActionButton(
                        Icons.edit_outlined,
                        colorScheme.primary,
                        _navigateToEdit,
                      ),
                      SizedBox(width: 10.w),
                      _buildActionButton(
                        Icons.delete_outline_rounded,
                        colorScheme.error,
                        _showDeleteConfirmation,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SlideTransition(
              position: _slideAnimation,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: radius,
                  border: Border.all(color: appColors.borderSubtle, width: 1),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42.r,
                        height: 42.r,
                        decoration: BoxDecoration(
                          color: categoryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          categoryIcon,
                          color: categoryColor,
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    primaryTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 14.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                if (isRecurring) ...[
                                  SizedBox(width: 6.w),
                                  _buildRecurringBadge(frequency),
                                ],
                              ],
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              '$categoryName · ${_paymentMethodLabel(expense.method)} · $formattedDate',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 11.5.sp,
                                color: appColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Text(
                        formattedAmount,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onTap) {
    return Container(
      width: 38.r,
      height: 38.r,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Icon(
            icon,
            color: color,
            size: 18.sp,
          ),
        ),
      ),
    );
  }

  Widget _buildRecurringBadge(RecurringFrequency? frequency) {
    IconData icon;
    String tooltip;

    switch (frequency) {
      case RecurringFrequency.weekly:
        icon = Icons.view_week_rounded;
        tooltip = 'Weekly recurring expense';
        break;
      case RecurringFrequency.monthly:
        icon = Icons.calendar_month_rounded;
        tooltip = 'Monthly recurring expense';
        break;
      default:
        icon = Icons.repeat_rounded;
        tooltip = 'Recurring expense';
        break;
    }

    final primaryColor = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: EdgeInsets.all(3.r),
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: Icon(
          icon,
          size: 12.sp,
          color: primaryColor,
        ),
      ),
    );
  }
}
