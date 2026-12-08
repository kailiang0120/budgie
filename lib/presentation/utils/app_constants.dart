import 'currency_formatter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';

/// Application constants management class
class AppConstants {
  /// Currency list - BNM supported currencies for better exchange rate accuracy
  /// Ordered by popularity for Malaysian users
  static final List<String> currencies = [
    'MYR', // Malaysian Ringgit (base currency)
    'USD', // US Dollar
    'SGD', // Singapore Dollar
    'EUR', // Euro
    'CNY', // Chinese Yuan
    'AUD', // Australian Dollar
    'IDR', // Indonesian Rupiah
  ];

  /// Get all supported currencies from formatter (includes BNM supported currencies)
  static List<String> getAllSupportedCurrencies() {
    return CurrencyFormatter.getSupportedCurrencies();
  }

  /// Payment methods list
  static const List<String> paymentMethods = [
    'Card',
    'Cash',
    'E-Wallet',
    'Bank Transfer',
    'Other'
  ];

  /// Recurring payment options
  static const List<String> recurringOptions = [
    'One-time',
    'Weekly',
    'Monthly'
  ];

  /// Days of week for weekly recurring
  static const List<String> daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];

  /// Days of month for monthly recurring (1-31)
  static List<String> getDaysOfMonth() {
    return List.generate(31, (index) => (index + 1).toString());
  }

  /// Date formats
  static const String dateFormat = 'yyyy MMMM dd';
  static const String timeFormat = 'HH : mm : ss';
  static const String monthYearFormat = 'MMMM yyyy';
  static const String shortDateFormat = 'MMM dd, yyyy';
  static const String shortTimeFormat = 'HH:mm';

  /// Form validation messages
  static const String requiredFieldMessage = 'This field is required';
  static const String invalidNumberMessage = 'Please enter a valid number';
  static const String positiveNumberMessage =
      'Amount must be greater than zero';

  /// Success messages
  static const String expenseAddedMessage = 'Expense added successfully';
  static const String budgetSavedMessage = 'Budget saved successfully';
  static const String dataRefreshedMessage = 'Data refreshed successfully';
  static const String expenseDeletedMessage = 'Expense deleted successfully';

  /// Error messages
  static const String generalErrorMessage =
      'An error occurred. Please try again.';
  static const String networkErrorMessage =
      'Network error. Please check your connection.';
  static const String dataLoadErrorMessage =
      'Failed to load data. Please try again.';

  /// Screen titles
  static const String newExpenseTitle = 'New Expense';
  static const String setBudgetTitle = 'Set Budget';
  static const String analyticsTitle = 'Analytics';
  static const String settingsTitle = 'Settings';
  static const String homeTitle = 'Home';
  static const String goalsTitle = 'Financial Goals';
  static const String editExpenseTitle = 'Edit Expense';

  /// Button texts
  static const String saveButtonText = 'Save';
  static const String addButtonText = 'Add';
  static const String cancelButtonText = 'Cancel';
  static const String currentTimeButtonText = 'Current Time';
  static const String deleteButtonText = 'Delete';
  static const String confirmButtonText = 'Confirm';
  static const String editButtonText = 'Edit';
  static const String refreshButtonText = 'Refresh';
  static const String closeButtonText = 'Close';

  /// Action in progress status texts
  static const String addingText = 'Adding...';
  static const String savingText = 'Saving...';
  static const String loadingText = 'Loading...';
  static const String deletingText = 'Deleting...';
  static const String processingText = 'Processing...';

  /// Card titles
  static const String budgetCardTitle = 'Total Budget';
  static const String expensesCardTitle = 'Expenses';
  static const String categoryDistributionTitle = 'Category Distribution';
  static const String spendingTrendsTitle = 'Spending Trends';
  static const String topCategoriesTitle = 'Top Categories';
  static const String dailySpendingTitle = 'Daily Spending Pattern';

  /// Profile section titles

  /// Text sizes (design logical pixels; apply `.sp` at point of use)
  static const double textSizeXXSmall = 10.0;
  static const double textSizeXSmall = 12.0;
  static const double textSizeSmall = 14.0;
  static const double textSizeMedium = 16.0;
  static const double textSizeLarge = 18.0;
  static const double textSizeXLarge = 20.0;
  static const double textSizeXXLarge = 22.0;
  static const double textSizeHuge = 26.0;
  static const double textSizeGiant = 30.0;

  /// Spacing constants (design logical pixels; apply `.w` / `.h` at point of use)
  static const double spacingXXSmall = 2.0;
  static const double spacingXSmall = 4.0;
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 12.0;
  static const double spacingLarge = 16.0;
  static const double spacingXLarge = 20.0;
  static const double spacingXXLarge = 24.0;
  static const double spacingHuge = 32.0;

  /// Icon sizes (design logical pixels; apply `.sp` at point of use)
  static const double iconSizeSmall = 16.0;
  static const double iconSizeMedium = 20.0;
  static const double iconSizeLarge = 24.0;
  static const double iconSizeXLarge = 28.0;
  static const double iconSizeXXLarge = 32.0;

  /// Border radius (design logical pixels; apply `.r` at point of use)
  static const double borderRadiusSmall = 8.0;
  static const double borderRadiusMedium = 14.0;
  static const double borderRadiusLarge = 16.0;
  static const double borderRadiusXLarge = 24.0;
  static const double borderRadiusCircular = 45.0;

  /// Card elevations
  static const double elevationSmall = 1.0;
  static const double elevationStandard = 2.0;
  static const double elevationLarge = 4.0;

  /// Animation durations
  static const Duration animationDurationShort = Duration(milliseconds: 150);
  static const Duration animationDurationMedium = Duration(milliseconds: 300);
  static const Duration animationDurationLong = Duration(milliseconds: 500);

  /// Opacity values
  static const double opacityOverlay = 0.1;
  static const double opacityLow = 0.15;
  static const double opacityMedium = 0.25;
  static const double opacityHigh = 0.35;
  static const double opacityVeryHigh = 0.45;
  static const double opacityDisabled = 0.6;
  static const double opacityFull = 0.7;

  /// Component sizes (design logical pixels; apply `.h` at point of use)
  static const double componentHeightSmall = 36.0;
  static const double componentHeightStandard = 48.0;
  static const double componentHeightLarge = 56.0;

  /// Bottom padding for screens with FAB and bottom nav (apply `.h` at point of use)
  static const double bottomPaddingWithNavBar = 140.0;

  /// Container padding (scaled once per access)
  static EdgeInsets get containerPaddingSmall => EdgeInsets.all(spacingSmall.w);
  static EdgeInsets get containerPaddingMedium =>
      EdgeInsets.all(spacingMedium.w);
  static EdgeInsets get containerPaddingLarge => EdgeInsets.all(spacingLarge.w);

  /// Card margins (scaled once per access)
  static EdgeInsets get cardMarginStandard =>
      EdgeInsets.only(bottom: spacingLarge.h);
  static EdgeInsets get cardMarginSmall =>
      EdgeInsets.only(bottom: spacingSmall.h);

  /// Screen paddings (scaled once per access)
  static EdgeInsets get screenPadding => EdgeInsets.all(spacingLarge.w);
  static EdgeInsets get screenPaddingHorizontal =>
      EdgeInsets.symmetric(horizontal: spacingLarge.w);
  static EdgeInsets get screenPaddingVertical =>
      EdgeInsets.symmetric(vertical: spacingLarge.h);
}
