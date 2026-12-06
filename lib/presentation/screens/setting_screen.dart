import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../core/constants/routes.dart';
import '../../app/routing/page_transition.dart';
import '../../app/routing/navigation_helper.dart';
import '../../presentation/viewmodels/theme_viewmodel.dart';
import '../../presentation/viewmodels/budget_viewmodel.dart';

import '../../data/infrastructure/services/permission_handler_service.dart';
import '../../data/infrastructure/services/settings_service.dart';
import '../../data/infrastructure/services/background_task_service.dart';
import '../../di/injection_container.dart' as di;
import '../widgets/setting_tile.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/animated_float_button.dart';
import '../widgets/exchange_rate_status_widget.dart';
import '../utils/app_constants.dart';
import '../utils/currency_formatter.dart';
import 'add_expense_screen.dart';
import 'notification_test_screen.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  late SettingsService _settingsService;
  late PermissionHandlerService _permissionHandler;
  late BackgroundTaskService _backgroundTaskService;
  bool _isLoading = true;
  bool _isCurrencyUpdating = false; // Track currency update state
  String _currentCurrency = 'MYR'; // Local state for currency

  // Get services - using the new consolidated services
  // Note: NotificationListenerService is available through DI when needed

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      // Initialize services with null checks and error handling
      try {
        _settingsService = di.sl<SettingsService>();
        if (kDebugMode) {
          debugPrint('✅ SettingsService initialized successfully');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('setting_screen: Diagnostic output redacted');
        }
        // Create a new instance if DI fails
        _settingsService = di.sl<SettingsService>();
      }

      try {
        _permissionHandler = di.sl<PermissionHandlerService>();
        if (kDebugMode) {
          debugPrint('✅ PermissionHandlerService initialized successfully');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('setting_screen: Diagnostic output redacted');
        }
        // We'll handle null _permissionHandler in methods that use it
      }

      try {
        _backgroundTaskService = di.sl<BackgroundTaskService>();
        if (kDebugMode) {
          debugPrint('✅ BackgroundTaskService initialized successfully');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('setting_screen: Diagnostic output redacted');
        }
        // We'll handle null _backgroundTaskService in methods that use it
      }

      // NotificationListenerService is available through DI when needed
      if (kDebugMode) {
        debugPrint('✅ NotificationListenerService available through DI');
      }

      // Add listener after services are initialized
      _settingsService.addListener(_onSettingsChanged);

      // Initialize local state with settings values
      _currentCurrency = _settingsService.currency;

      setState(() {
        _isLoading = false;
      });

      // Check if permissions match settings
      await _checkNotificationPermissionStatus();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('setting_screen: Diagnostic output redacted');
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) {
      setState(() {
        // Update local state when settings change
        _currentCurrency = _settingsService.currency;
      });
    }
  }

  Future<void> _checkNotificationPermissionStatus() async {
    try {
      // Check if _permissionHandler is available
      try {
        _permissionHandler = di.sl<PermissionHandlerService>();
      } catch (e) {
        if (kDebugMode) {
          debugPrint('setting_screen: Diagnostic output redacted');
        }
        return; // Exit early if we can't get the permission handler
      }

      final hasNotificationPermission = await _permissionHandler
          .hasPermissionsForFeature(PermissionFeature.notifications);

      // Only show a warning if app setting is ON but OS permission is OFF
      if (_settingsService.allowNotification && !hasNotificationPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Notification permission is disabled in system settings. Please enable it for full functionality.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
      // Do NOT update the app setting here!
    } catch (e) {
      if (kDebugMode) {
        debugPrint('setting_screen: Diagnostic output redacted');
      }
    }
  }

  Future<void> _updateCurrency(String value) async {
    try {
      // Get BudgetViewModel to update budget with new currency
      final budgetViewModel =
          Provider.of<BudgetViewModel>(context, listen: false);

      if (kDebugMode) {
        debugPrint('SettingsScreen: Currency change initiated');
      }

      // Update local state immediately and set loading state
      setState(() {
        _currentCurrency = value;
        _isCurrencyUpdating = true;
      });

      // Convert the current month's budget before saving the preference.
      if (kDebugMode) {
        debugPrint('SettingsScreen: Budget currency conversion started');
      }
      await budgetViewModel.onCurrencyChanged(value);
      await _settingsService.updateCurrency(value);

      // Show a success message to the user
      if (mounted) {
        setState(() {
          _isCurrencyUpdating = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Currency set to $value. The current month budget was converted; older budgets keep their currencies.'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint('SettingsScreen: Error updating currency');
      }

      // Revert local state on error and clear loading state
      setState(() {
        _currentCurrency = _settingsService.currency;
        _isCurrencyUpdating = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Failed to update currency. Check your connection and try again.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<void> _handleNotificationToggle(bool value) async {
    try {
      // Update UI immediately for better responsiveness
      setState(() {
        // This will make the toggle respond immediately
      });

      // Check if we need to request notification permissions
      if (value) {
        // Show a loading indicator
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Requesting notification permissions...'),
              duration: Duration(seconds: 1),
            ),
          );
        }

        // Use the PermissionHandlerService to request permissions
        final permissionResult =
            await _permissionHandler.requestPermissionsForFeature(
          PermissionFeature.notifications,
          context,
        );

        if (!permissionResult.isGranted) {
          // Permission denied, update UI to reflect this
          if (mounted) {
            setState(() {
              // Force UI refresh to show correct state
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    'Notification permission was denied: ${permissionResult.message}'),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 2),
              ),
            );
          }
          return;
        }

        // Update the settings if permission was granted
        await _settingsService.updateNotificationSetting(true);
      } else {
        // If turning off, just update the setting and optionally guide user to system settings
        await _settingsService.updateNotificationSetting(false);

        // Optionally show guidance for manually disabling system permissions
        if (await _permissionHandler
            .hasPermissionsForFeature(PermissionFeature.notifications)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'App notification monitoring disabled. You can also disable system permissions in device settings if desired.'),
                backgroundColor: Colors.grey,
                duration: Duration(seconds: 3),
              ),
            );
          }
        }
      }

      if (kDebugMode) {
        debugPrint('setting_screen: Diagnostic output redacted');
      }

      // Show confirmation
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(value
                ? 'Notification monitoring enabled'
                : 'Notification monitoring disabled'),
            backgroundColor: value ? Colors.green : Colors.grey,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('setting_screen: Diagnostic output redacted');
      }
      // Ensure the setting is off if any catastrophic error occurs.
      if (_settingsService.allowNotification) {
        await _settingsService.updateNotificationSetting(false);
      }

      // Force refresh UI
      if (mounted) {
        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error enabling notifications: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  // Handle auto budget reallocation toggle
  Future<void> _handleAutoBudgetToggle(bool value) async {
    try {
      // Update UI immediately for better responsiveness
      setState(() {
        // This will make the toggle respond immediately
      });

      // Update the setting in SettingsService
      await _settingsService.updateAutoBudgetSetting(value);

      // Handle background task scheduling for auto reallocation
      try {
        _backgroundTaskService = di.sl<BackgroundTaskService>();
      } catch (e) {
        if (kDebugMode) {
          debugPrint('setting_screen: Diagnostic output redacted');
        }
        throw Exception('Background service is not available');
      }

      if (value) {
        // Schedule auto reallocation task
        await _backgroundTaskService.scheduleAutoReallocationTask();
        if (kDebugMode) {
          debugPrint('✅ Auto budget reallocation task scheduled');
        }
      } else {
        // Cancel auto reallocation task
        await _backgroundTaskService.cancelAutoReallocationTask();
        if (kDebugMode) {
          debugPrint('❌ Auto budget reallocation task canceled');
        }
      }

      if (mounted) {
        if (value) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Auto budget reallocation enabled. Your budget will be optimized daily.'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Auto budget reallocation disabled.'),
              backgroundColor: Colors.grey,
              duration: Duration(seconds: 1),
            ),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('setting_screen: Diagnostic output redacted');
      }
      if (mounted) {
        // Reset UI state on error
        setState(() {
          // Force refresh UI to show correct state
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update auto budget setting: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeViewModel = Provider.of<ThemeViewModel>(context);

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Setting',
          style:
              TextStyle(color: Theme.of(context).textTheme.titleLarge?.color),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1.h),
          child: Container(
            color: Theme.of(context).dividerColor,
            height: 0.5.h,
          ),
        ),
      ),
      body: ListView(
        children: [
          SizedBox(height: AppConstants.spacingSmall.h),

          // Currency Section
          Stack(
            children: [
              DropdownSettingTile<String>(
                icon: Icons.currency_exchange,
                title: 'Currency',
                subtitle: 'Select your preferred currency',
                value: _currentCurrency,
                items: AppConstants.currencies,
                onChanged: (value) {
                  if (value != null && !_isCurrencyUpdating) {
                    _updateCurrency(value);
                  }
                },
                itemLabelBuilder: (item) =>
                    '$item - ${CurrencyFormatter.getCurrencyName(item)}',
                enabled: !_isCurrencyUpdating,
              ),
              if (_isCurrencyUpdating)
                Positioned.fill(
                  child: AbsorbPointer(
                    absorbing: true,
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.1),
                      margin:
                          EdgeInsets.only(bottom: 8.h, left: 16.w, right: 16.w),
                      child: Center(
                        child: SizedBox(
                          width: 20.w,
                          height: 20.w,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.w,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // Exchange rate status
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: AppConstants.spacingLarge.w,
                vertical: AppConstants.spacingSmall.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Row(
                  children: [
                    Expanded(child: ExchangeRateStatusWidget()),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  'Exchange rates are automatically updated from Bank Negara Malaysia\'s official API',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeSmall.sp,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

          // Dark theme toggle
          SwitchSettingTile(
            icon: Icons.dark_mode,
            title: 'Dark Theme',
            subtitle: 'Toggle between light and dark mode',
            value: themeViewModel.isDarkMode,
            onChanged: (v) {
              themeViewModel.toggleTheme();
            },
          ),

          // Notification toggle
          SwitchSettingTile(
            icon: Icons.notifications,
            title: 'Allow notification',
            subtitle:
                'Enable notification monitoring for automatic expense detection',
            value: _settingsService.allowNotification,
            onChanged: _handleNotificationToggle,
          ),

          // Auto budget reallocation toggle
          SwitchSettingTile(
            icon: Icons.auto_awesome,
            title: 'Auto budget reallocation',
            subtitle:
                'Automatically optimize budget allocation using AI analysis',
            value: _settingsService.autoBudget,
            onChanged: _handleAutoBudgetToggle,
          ),

          // Financial Profile Setting
          SettingTile(
            icon: Icons.psychology_rounded,
            title: 'Financial Profile',
            subtitle: 'Configure your financial behavior and AI preferences',
            onTap: () {
              NavigationHelper.navigateToFinancialProfile(context);
            },
          ),

          // Divider for testing section
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: AppConstants.spacingLarge.w,
                vertical: AppConstants.spacingSmall.h),
            child: Divider(
              color: Theme.of(context).dividerColor,
              thickness: 0.5.h,
            ),
          ),

          // Notification API Test Button
          SettingTile(
            icon: Icons.notifications_active,
            title: 'Notification Test Center',
            subtitle: 'Test and manage notification features',
            onTap: () {
              Navigator.push(
                context,
                PageTransition(
                  child: const NotificationTestScreen(),
                  type: TransitionType.smoothSlideRight,
                  settings: const RouteSettings(name: Routes.notificationTest),
                ),
              );
            },
          ),

          // Add some space at the bottom for better UI
          SizedBox(height: AppConstants.bottomPaddingWithNavBar.h),
        ],
      ),
      extendBody: true,
      floatingActionButton: AnimatedFloatButton(
        onPressed: () {
          Navigator.push(
            context,
            PageTransition(
              child: const AddExpenseScreen(),
              type: TransitionType.fadeAndSlideUp,
              settings: const RouteSettings(name: Routes.expenses),
            ),
          );
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        shape: const CircleBorder(),
        enableFeedback: true,
        reactToRouteChange: true,
        child: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimary),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomNavBar(
        currentIndex: 3, // Settings tab at position 3
        onTap: (idx) {
          // Navigation is handled in BottomNavBar
        },
      ),
    );
  }
}
