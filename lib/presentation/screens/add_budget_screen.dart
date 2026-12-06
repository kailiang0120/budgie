import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import '../../domain/entities/budget.dart';
import '../viewmodels/budget_viewmodel.dart';
import '../viewmodels/expenses_viewmodel.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';
import '../utils/category_manager.dart';
import '../utils/dialog_utils.dart';
import '../utils/snackbar_utils.dart';
import '../widgets/app_progress_bar.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/submit_button.dart';
import '../utils/currency_formatter.dart';
import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;

class AddBudgetScreen extends StatefulWidget {
  final String? monthId;

  const AddBudgetScreen({
    super.key,
    this.monthId,
  });

  @override
  State<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends State<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  // Use ValueNotifier instead of direct setState calls
  final ValueNotifier<double?> _totalBudgetNotifier =
      ValueNotifier<double?>(null);
  final ValueNotifier<double> _totalAllocatedNotifier =
      ValueNotifier<double>(0);
  final ValueNotifier<double> _savingsNotifier = ValueNotifier<double>(0);

  // Add a controller for the total budget field
  final TextEditingController _totalBudgetController = TextEditingController();

  // Map to track percentage allocations for each category
  final Map<String, double> _categoryPercentages = {};
  // Map to track if sliders are being dragged (to avoid text/slider update loops)
  final Map<String, bool> _isDraggingSlider = {};

  // Date related properties
  DateTime _selectedDate = DateTime.now();
  String _currentMonthId = '';

  // Currency from settings (default value)
  String _currency = 'MYR';

  // 使用类别ID作为键的控制器映射
  final Map<String, TextEditingController> _categoryControllers = {};

  // 获取预算使用的类别ID列表
  List<String> get _budgetCategoryIds => CategoryManager.getBudgetCategoryIds();

  @override
  void dispose() {
    // Dispose all controllers
    for (var c in _categoryControllers.values) {
      c.dispose();
    }
    _categoryControllers.clear();
    _categoryPercentages.clear();
    _isDraggingSlider.clear();

    // Dispose all notifiers
    _totalBudgetNotifier.dispose();
    _totalAllocatedNotifier.dispose();
    _savingsNotifier.dispose();

    // Dispose the total budget controller
    _totalBudgetController.dispose();

    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _currentMonthId = widget.monthId ?? _getMonthIdFromDate(_selectedDate);

    // Parse the month ID to get the date if provided
    if (widget.monthId != null) {
      try {
        final parts = widget.monthId!.split('-');
        if (parts.length == 2) {
          final year = int.parse(parts[0]);
          final month = int.parse(parts[1]);
          _selectedDate = DateTime(year, month);
        }
      } catch (e) {
        // If parsing fails, use current date
        _selectedDate = DateTime.now();
      }
    }

    // Get currency from settings service
    final settingsService = di.sl<SettingsService>();
    _currency = settingsService.currency;
    if (kDebugMode) {
      debugPrint('AddBudgetScreen: Currency loaded from settings');
    }

    _setupListeners();

    // Setup controller listener to update the notifier (one-way only)
    _totalBudgetController.addListener(() {
      final value = _totalBudgetController.text.isEmpty
          ? null
          : double.tryParse(_totalBudgetController.text);

      // Only update if the value actually changed to avoid infinite loops
      if (_totalBudgetNotifier.value != value) {
        _totalBudgetNotifier.value = value;
      }
    });

    // Add listener for total budget changes (but don't update controller here)
    _totalBudgetNotifier.addListener(() {
      _onTotalBudgetChanged(_totalBudgetNotifier.value);
    });

    // Use post-frame callback to load budget data after the build is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (widget.monthId != null) {
          _loadBudgetData(_currentMonthId);
        }
      }
    });
  }

  String _getMonthIdFromDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  void _setupListeners() {
    // Listen for changes to both total budget and allocated budget to calculate savings
    _totalAllocatedNotifier.addListener(_calculateSavings);
    _totalBudgetNotifier.addListener(_calculateSavings);

    // Create controllers for each category
    for (final catId in _budgetCategoryIds) {
      if (!_categoryControllers.containsKey(catId)) {
        final controller = TextEditingController();
        _categoryControllers[catId] = controller;

        // Initialize category percentages to 0
        _categoryPercentages[catId] = 0.0;
        _isDraggingSlider[catId] = false;

        // Use a debounced listener to avoid excessive calculations
        controller.addListener(() {
          // Only update percentages if not currently dragging slider
          if (!(_isDraggingSlider[catId] ?? false)) {
            // Debounce rapid text changes
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) {
                _updatePercentageFromAmount(catId);
                _calculateTotalAllocated();
              }
            });
          }
        });
      }
    }
  }

  void _calculateSavings() {
    final totalBudget = _totalBudgetNotifier.value ?? 0;
    final totalAllocated = _totalAllocatedNotifier.value;
    final savings = totalBudget - totalAllocated;

    final newSavings = savings > 0 ? savings : 0.0;

    // Only update if the value actually changed
    if (_savingsNotifier.value != newSavings) {
      _savingsNotifier.value = newSavings;
    }
  }

  void _loadBudgetData(String monthId) async {
    if (!mounted) return;

    final budgetVM = Provider.of<BudgetViewModel>(context, listen: false);

    // 直接从数据库加载预算数据
    // 预算的剩余金额已经在添加/更新/删除支出时自动更新到数据库
    await budgetVM.loadBudget(monthId, checkCurrency: true);

    if (!mounted) return;

    final budget = budgetVM.budget;
    if (kDebugMode) {
      debugPrint('AddBudgetScreen: Loading budget data');
      debugPrint('AddBudgetScreen: Budget lookup completed');
    }

    if (budget != null) {
      if (kDebugMode) {
        debugPrint('AddBudgetScreen: Budget data loaded');
      }

      // Update currency from the loaded budget if it exists
      if (_currency != budget.currency) {
        setState(() {
          _currency = budget.currency;
        });
      }

      // Use a local variable first to avoid multiple notifier updates
      final newTotalBudget = budget.total;

      // Update controller and notifier with the budget total value
      if (_totalBudgetController.text != newTotalBudget.toString()) {
        _totalBudgetController.text = newTotalBudget.toString();
        if (kDebugMode) {
          debugPrint('AddBudgetScreen: Budget controller updated');
        }
      }

      // The controller listener will automatically update the notifier
      // No need to manually update _totalBudgetNotifier here

      // Update category controllers without triggering listeners
      for (final catId in _budgetCategoryIds) {
        if (_categoryControllers.containsKey(catId)) {
          final controller = _categoryControllers[catId]!;
          final budgetValue =
              budget.categories[catId]?.budget.toString() ?? '0.0';

          // Only update if different to avoid unnecessary rebuilds
          if (controller.text != budgetValue) {
            controller.text = budgetValue;
          }

          // Update category percentages
          if (newTotalBudget > 0) {
            final categoryBudget = budget.categories[catId]?.budget ?? 0;
            _categoryPercentages[catId] =
                (categoryBudget / newTotalBudget * 100).clamp(0.0, 100.0);
          } else {
            _categoryPercentages[catId] = 0.0;
          }
        }
      }
    } else {
      if (kDebugMode) {
        debugPrint('AddBudgetScreen: No budget found');
      }

      // If no budget exists, get currency from settings
      final settingsService = di.sl<SettingsService>();
      if (_currency != settingsService.currency) {
        setState(() {
          _currency = settingsService.currency;
        });
      }

      // Clear the controller - the listener will handle updating the notifier
      if (_totalBudgetController.text.isNotEmpty) {
        _totalBudgetController.text = '';
        if (kDebugMode) {
          debugPrint('AddBudgetScreen: Budget controller cleared');
        }
      }

      // Clear category controllers
      for (final catId in _budgetCategoryIds) {
        if (_categoryControllers.containsKey(catId)) {
          _categoryControllers[catId]!.text = '';
          _categoryPercentages[catId] = 0.0;
        }
      }
    }

    // Calculate allocated budget after all controllers are updated
    _calculateTotalAllocated();
  }

  void _calculateTotalAllocated() {
    double total = 0;
    for (final catId in _budgetCategoryIds) {
      final controller = _categoryControllers[catId];
      if (controller != null) {
        final text = controller.text.trim();
        if (text.isNotEmpty) {
          final val = double.tryParse(text);
          if (val != null) {
            total += val;
          }
        }
        // If text is empty, we treat it as 0.0
      }
    }

    // Only update if the value actually changed
    if (_totalAllocatedNotifier.value != total) {
      _totalAllocatedNotifier.value = total;
    }
  }

  void _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      setState(() {
        _isSubmitting = true;
      });

      final totalBudget = _totalBudgetNotifier.value;
      if (totalBudget == null) {
        throw Exception('Please enter a total budget amount');
      }

      debugPrint('AddBudgetScreen: Saving budget');

      final Map<String, CategoryBudget> cats = {};

      for (final catId in _budgetCategoryIds) {
        final controller = _categoryControllers[catId];
        if (controller != null) {
          final text = controller.text.trim();
          // Accept empty text as 0.0 or any valid number including zero
          final val = text.isNotEmpty ? (double.tryParse(text) ?? 0.0) : 0.0;
          // Initially set budget left = budget
          cats[catId] = CategoryBudget(budget: val, left: val);
          if (kDebugMode) {
            debugPrint('AddBudgetScreen: Category budget prepared');
          }
        }
      }

      if (!mounted) return;
      final budgetVM = Provider.of<BudgetViewModel>(context, listen: false);
      final expensesVM = Provider.of<ExpensesViewModel>(context, listen: false);

      // Get the user's current currency setting
      final settingsService = di.sl<SettingsService>();
      if (_currency != settingsService.currency) {
        setState(() {
          _currency = settingsService.currency;
        });
      }

      // Ensure month ID is properly formatted
      if (!_currentMonthId.contains('-') ||
          _currentMonthId.split('-').length != 2) {
        if (kDebugMode) {
          debugPrint('AddBudgetScreen: Invalid month ID format');
        }

        // Fix the month ID format if needed
        final now = DateTime.now();
        _currentMonthId = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        if (kDebugMode) {
          debugPrint('AddBudgetScreen: Month ID corrected');
        }
      }

      // Get year and month from month ID and calculate remaining budget
      try {
        final parts = _currentMonthId.split('-');
        if (parts.length == 2) {
          final year = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);

          if (year != null && month != null) {
            // Calculate total allocated to categories
            final totalAllocated =
                cats.values.fold(0.0, (sum, cat) => sum + cat.budget);

            // Create new budget object with current currency
            final newBudget = Budget(
              total: totalBudget,
              left: totalBudget,
              categories: cats,
              saving: totalBudget -
                  totalAllocated, // Calculate saving as unallocated budget
              currency: _currency, // Use the current currency from settings
            );

            // Get expenses for current month
            final expenses = expensesVM.getExpensesForMonth(year, month);

            // First save the new budget
            await budgetVM.saveBudget(_currentMonthId, newBudget);

            // Then calculate the budget with expenses factored in
            await budgetVM.calculateBudgetRemaining(expenses, _currentMonthId);

            // Verify the budget was saved
            await Future.delayed(const Duration(milliseconds: 300));
            await budgetVM.loadBudget(_currentMonthId);

            // Force a refresh of the budget
            await budgetVM.refreshBudget(_currentMonthId);
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('AddBudgetScreen: Error calculating budget during save');
        }
        rethrow; // Re-throw to show error message
      }

      if (!mounted) return;

      SnackbarUtils.showInfo(
        context,
        AppConstants.budgetSavedMessage,
        duration: const Duration(seconds: 2),
        floating: false,
      );

      // Use Future.delayed to ensure budget update before returning to previous page
      // This ensures user sees latest data when returning to analytics page
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          Navigator.pop(
              context, true); // Return true to indicate budget was saved
        }
      });
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Error: ${e.toString()}',
          duration: const Duration(seconds: 3),
          floating: false,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // Update percentage based on the amount entered in text field
  void _updatePercentageFromAmount(String categoryId) {
    final totalBudget = _totalBudgetNotifier.value ?? 0;
    if (totalBudget <= 0) return;

    final controller = _categoryControllers[categoryId];
    if (controller != null) {
      final text = controller.text.trim();
      final amount = text.isNotEmpty ? (double.tryParse(text) ?? 0.0) : 0.0;

      // Calculate percentage (0-100)
      final percentage = (amount / totalBudget * 100).clamp(0.0, 100.0);

      setState(() {
        _categoryPercentages[categoryId] = percentage;
      });
    }
  }

  // Update amount based on slider percentage
  void _updateAmountFromPercentage(String categoryId, double percentage) {
    final totalBudget = _totalBudgetNotifier.value ?? 0;
    if (totalBudget <= 0) return;

    // Calculate amount based on percentage of total budget
    final amount = (percentage / 100 * totalBudget).toStringAsFixed(2);

    final controller = _categoryControllers[categoryId];
    if (controller != null && controller.text != amount) {
      // Mark that we're updating from slider to avoid loops
      _isDraggingSlider[categoryId] = true;

      controller.text = amount;

      // Reset dragging flag after text update
      Future.delayed(const Duration(milliseconds: 50), () {
        _isDraggingSlider[categoryId] = false;
      });
    }
  }

  // Calculate total allocated percentage
  double _getTotalAllocatedPercentage() {
    return _categoryPercentages.values.fold(0.0, (sum, value) => sum + value);
  }

  // Add total budget changed handler
  void _onTotalBudgetChanged(double? newTotal) {
    // Update all category amounts based on their percentages when total budget changes
    if (newTotal != null && newTotal > 0) {
      // Update all category amounts based on their percentages
      for (final catId in _budgetCategoryIds) {
        final percentage = _categoryPercentages[catId] ?? 0.0;
        if (percentage > 0) {
          // Only update if percentage is set
          _updateAmountFromPercentage(catId, percentage);
        }
      }
    }

    // Recalculate total allocated
    _calculateTotalAllocated();
  }

  @override
  Widget build(BuildContext context) {
    // Check for currency updates from settings service instead of just budget view model
    final settingsService = di.sl<SettingsService>();
    final budgetVM = Provider.of<BudgetViewModel>(context);

    // Priority order:
    // 1. Existing budget currency (if it exists)
    // 2. User's setting currency
    if (budgetVM.budget != null && _currency != budgetVM.budget!.currency) {
      setState(() {
        _currency = budgetVM.budget!.currency;
      });
    } else if (_currency != settingsService.currency) {
      setState(() {
        _currency = settingsService.currency;
      });
    }

    final currencySymbol = CurrencyFormatter.getCurrencySymbol(_currency);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          AppConstants.setBudgetTitle,
          style: TextStyle(
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        centerTitle: true,
        actions: [
          // Only show delete button if budget exists
          if (budgetVM.budget != null)
            IconButton(
              icon: const Icon(Icons.delete),
              color: colorScheme.error,
              onPressed: () => _showDeleteConfirmation(context),
              tooltip: 'Delete Budget',
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppConstants.screenPadding,
          children: [
            // Total budget card
            CustomCard.withTitle(
              title: 'Total Budget',
              icon: Icons.account_balance_wallet,
              iconColor: colorScheme.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<double?>(
                    valueListenable: _totalBudgetNotifier,
                    builder: (context, totalBudget, _) {
                      return CustomTextField.currency(
                        controller: _totalBudgetController,
                        labelText: 'Total Budget',
                        currencySymbol: currencySymbol,
                        isRequired: true,
                        allowZero: true,
                      );
                    },
                  ),
                  SizedBox(height: AppConstants.spacingXLarge.h),

                  // Budget allocation progress
                  ValueListenableBuilder<double?>(
                    valueListenable: _totalBudgetNotifier,
                    builder: (context, totalBudget, _) {
                      return ValueListenableBuilder<double>(
                        valueListenable: _totalAllocatedNotifier,
                        builder: (context, totalAllocated, _) {
                          final total = totalBudget ?? 0;
                          final percentage = total > 0
                              ? (totalAllocated / total * 100).clamp(0, 100)
                              : 0.0;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Allocated: $currencySymbol${totalAllocated.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: AppConstants.textSizeMedium.sp,
                                      color: appColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    '${percentage.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: AppConstants.textSizeMedium.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: AppConstants.spacingSmall.h),
                              AppProgressBar(
                                value: total > 0 ? totalAllocated / total : 0,
                                color: percentage > 100
                                    ? colorScheme.error
                                    : colorScheme.primary,
                              ),

                              // Show total percentage allocated
                              SizedBox(height: AppConstants.spacingLarge.h),

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Allocation:',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: AppConstants.textSizeMedium.sp,
                                      fontWeight: FontWeight.w500,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  Builder(builder: (context) {
                                    final totalPercentage =
                                        _getTotalAllocatedPercentage();
                                    final Color textColor =
                                        totalPercentage > 100
                                            ? colorScheme.error
                                            : totalPercentage == 100
                                                ? appColors.success
                                                : appColors.warning;

                                    return Text(
                                      '${totalPercentage.toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize:
                                            AppConstants.textSizeMedium.sp,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    );
                                  }),
                                ],
                              ),
                              SizedBox(height: AppConstants.spacingXXSmall.h),
                              Builder(builder: (context) {
                                final totalPercentage =
                                    _getTotalAllocatedPercentage();
                                final Color progressColor =
                                    totalPercentage > 100
                                        ? colorScheme.error
                                        : totalPercentage == 100
                                            ? appColors.success
                                            : appColors.warning;

                                return AppProgressBar(
                                  value: totalPercentage / 100,
                                  color: progressColor,
                                );
                              }),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),

            SizedBox(height: AppConstants.spacingLarge.h),

            // savings card
            ValueListenableBuilder<double>(
              valueListenable: _savingsNotifier,
              builder: (context, savings, _) {
                return CustomCard.withTitle(
                  title: 'Savings',
                  icon: Icons.savings,
                  iconColor: colorScheme.primary,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        vertical: AppConstants.spacingLarge.h),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Text(
                          '$currencySymbol${savings.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: AppConstants.textSizeHuge.sp,
                            fontWeight: FontWeight.bold,
                            color: savings > 0
                                ? appColors.success
                                : appColors.textMuted,
                          ),
                        ),
                        SizedBox(height: AppConstants.spacingSmall.h),
                        Text(
                          savings > 0
                              ? 'Available for savings'
                              : 'No savings available',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: AppConstants.textSizeMedium.sp,
                            color: savings > 0
                                ? appColors.success
                                : appColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            SizedBox(height: AppConstants.spacingLarge.h),

            // category budgets card
            CustomCard.withTitle(
              title: 'Category Budgets',
              icon: Icons.category,
              iconColor: colorScheme.primary,
              child: Column(
                children: _budgetCategoryIds.map((catId) {
                  final category = CategoryManager.getCategoryFromId(catId);
                  final categoryIcon = category != null
                      ? CategoryManager.getIcon(category)
                      : CategoryManager.getIconFromId(catId);
                  final categoryColor = category != null
                      ? CategoryManager.getColor(category)
                      : CategoryManager.getColorFromId(catId);
                  final categoryName = category != null
                      ? CategoryManager.getName(category)
                      : CategoryManager.getNameFromId(catId);

                  final categoryBudget = Provider.of<BudgetViewModel>(context)
                      .budget
                      ?.categories[catId];
                  final hasExistingBudget = categoryBudget != null;
                  final remainingBudget =
                      hasExistingBudget ? categoryBudget.left : 0.0;
                  final budgetPercentage =
                      hasExistingBudget && categoryBudget.budget > 0
                          ? (remainingBudget / categoryBudget.budget)
                              .clamp(0.0, 1.0)
                          : 0.0;

                  // status color based on remaining budget
                  final statusColor = remainingBudget <= 0
                      ? colorScheme.error
                      : budgetPercentage < 0.3
                          ? appColors.warning
                          : appColors.success;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                            bottom: AppConstants.spacingMedium.h),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 40.w,
                              height: 40.h,
                              decoration: BoxDecoration(
                                color: categoryColor
                                    .withAlpha((255 * AppConstants.opacityOverlay).toInt()),
                                borderRadius: BorderRadius.circular(
                                    AppConstants.borderRadiusMedium.r),
                              ),
                              child: Icon(
                                categoryIcon,
                                color: categoryColor,
                                size: AppConstants.iconSizeMedium.sp,
                              ),
                            ),
                            SizedBox(width: AppConstants.spacingMedium.w),
                            Expanded(
                              child: CustomTextField.currency(
                                controller: _categoryControllers[catId],
                                labelText: categoryName,
                                currencySymbol: currencySymbol,
                                // Allow zero values explicitly
                                allowZero: true,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Add percentage slider for budget allocation
                      Padding(
                        padding: EdgeInsets.only(
                            left: 52.w, bottom: AppConstants.spacingSmall.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Show percentage label
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Allocation:',
                                  style: TextStyle(
                                    fontSize: AppConstants.textSizeSmall.sp,
                                    color: appColors.textSecondary,
                                  ),
                                ),
                                ValueListenableBuilder<double?>(
                                  valueListenable: _totalBudgetNotifier,
                                  builder: (context, totalBudget, _) {
                                    // Only show percentages if total budget is set
                                    if (totalBudget == null ||
                                        totalBudget <= 0) {
                                      return Text(
                                        'Set total budget first',
                                        style: TextStyle(
                                          fontSize:
                                              AppConstants.textSizeSmall.sp,
                                          fontStyle: FontStyle.italic,
                                          color: appColors.textMuted,
                                        ),
                                      );
                                    }

                                    return Text(
                                      '${_categoryPercentages[catId]?.toStringAsFixed(1) ?? '0.0'}%',
                                      style: TextStyle(
                                        fontSize: AppConstants.textSizeSmall.sp,
                                        fontWeight: FontWeight.w600,
                                        color: categoryColor,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),

                            // Add slider
                            ValueListenableBuilder<double?>(
                              valueListenable: _totalBudgetNotifier,
                              builder: (context, totalBudget, _) {
                                // Disable slider if total budget is not set
                                final isEnabled =
                                    totalBudget != null && totalBudget > 0;

                                return Opacity(
                                  opacity: isEnabled ? 1.0 : 0.5,
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      trackHeight: 4.h,
                                      thumbShape: RoundSliderThumbShape(
                                        enabledThumbRadius: 6.r,
                                      ),
                                      overlayShape: RoundSliderOverlayShape(
                                        overlayRadius: 14.r,
                                      ),
                                      activeTrackColor: categoryColor,
                                      inactiveTrackColor:
                                          appColors.progressTrack,
                                      thumbColor: categoryColor,
                                      overlayColor: categoryColor
                                          .withAlpha((255 * AppConstants.opacityHigh).toInt()),
                                    ),
                                    child: Slider(
                                      value: _categoryPercentages[catId] ?? 0.0,
                                      min: 0.0,
                                      max: 100.0,
                                      divisions: 100,
                                      onChanged: isEnabled
                                          ? (newValue) {
                                              final otherCategoriesTotal =
                                                  _getTotalAllocatedPercentage() -
                                                      (_categoryPercentages[
                                                              catId] ??
                                                          0.0);

                                              final maxAllowed =
                                                  (100.0 - otherCategoriesTotal)
                                                      .clamp(0.0, 100.0);
                                              final clampedValue = newValue
                                                  .clamp(0.0, maxAllowed);

                                              setState(() {
                                                _categoryPercentages[catId] =
                                                    clampedValue;
                                              });

                                              _updateAmountFromPercentage(
                                                  catId, clampedValue);
                                              _calculateTotalAllocated();
                                            }
                                          : null,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      if (hasExistingBudget) ...[
                        Padding(
                          padding: EdgeInsets.only(
                              left: 52.w, bottom: AppConstants.spacingLarge.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Remaining:',
                                    style: TextStyle(
                                      fontSize: AppConstants.textSizeSmall.sp,
                                      color: appColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    '$currencySymbol${remainingBudget.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: AppConstants.textSizeSmall.sp,
                                      fontWeight: FontWeight.w600,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: AppConstants.spacingXXSmall.h),
                              AppProgressBar(
                                value: budgetPercentage,
                                color: statusColor,
                                height: 4.0,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: AppConstants.screenPadding,
        margin: EdgeInsets.only(bottom: AppConstants.spacingLarge.h),
        decoration: BoxDecoration(
          color: theme.cardColor,
          boxShadow: [
            BoxShadow(
              color: appColors.shadow.withAlpha((255 * 0.05).toInt()),
              blurRadius: 10.r,
              offset: Offset(0, -5.h),
            ),
          ],
        ),
        child: SubmitButton(
          text: '${AppConstants.saveButtonText} ${AppConstants.setBudgetTitle}',
          isLoading: _isSubmitting,
          onPressed: _saveBudget,
          icon: Icons.save,
        ),
      ),
    );
  }

  /// Show confirmation dialog before deleting budget
  Future<void> _showDeleteConfirmation(BuildContext context) async {
    final confirmed = await DialogUtils.showDeleteConfirmation(
      context,
      title: 'Delete Budget',
      content:
          'Are you sure you want to delete this budget? This action cannot be undone.',
    );

    if (confirmed && mounted) {
      await _deleteBudget();
    }
  }

  /// Delete the current budget
  Future<void> _deleteBudget() async {
    try {
      setState(() {
        _isSubmitting = true;
      });

      final budgetVM = Provider.of<BudgetViewModel>(context, listen: false);

      // Delete the budget
      await budgetVM.deleteBudget(_currentMonthId);

      if (mounted) {
        SnackbarUtils.showSuccess(
          context,
          'Budget deleted successfully',
          duration: const Duration(seconds: 2),
          floating: false,
        );

        // Return to previous screen
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Error: ${e.toString()}',
          duration: const Duration(seconds: 3),
          floating: false,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }
}
