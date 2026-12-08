import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../app/routing/navigation_helper.dart';
import '../../app/routing/page_transition.dart';
import '../../core/constants/routes.dart';
import '../../data/infrastructure/services/background_task_service.dart';
import '../../data/infrastructure/services/permission_handler_service.dart';
import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;
import '../../presentation/viewmodels/budget_viewmodel.dart';
import '../../presentation/viewmodels/theme_viewmodel.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/snackbar_utils.dart';
import '../widgets/animated_float_button.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/exchange_rate_status_widget.dart';
import '../widgets/setting_tile.dart';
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
  bool _isCurrencyUpdating = false;
  String _currentCurrency = 'MYR';

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      _settingsService = di.sl<SettingsService>();
      try {
        _permissionHandler = di.sl<PermissionHandlerService>();
      } catch (_) {}
      try {
        _backgroundTaskService = di.sl<BackgroundTaskService>();
      } catch (_) {}

      _settingsService.addListener(_onSettingsChanged);
      _currentCurrency = _settingsService.currency;

      setState(() {
        _isLoading = false;
      });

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
        _currentCurrency = _settingsService.currency;
      });
    }
  }

  Future<void> _checkNotificationPermissionStatus() async {
    try {
      try {
        _permissionHandler = di.sl<PermissionHandlerService>();
      } catch (_) {
        return;
      }

      final hasNotificationPermission = await _permissionHandler
          .hasPermissionsForFeature(PermissionFeature.notifications);

      if (_settingsService.allowNotification && !hasNotificationPermission) {
        if (mounted) {
          SnackbarUtils.showWarning(
            context,
            'Notification permission is disabled in system settings. Please enable it for full functionality.',
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _updateCurrency(String value) async {
    try {
      final budgetViewModel =
          Provider.of<BudgetViewModel>(context, listen: false);

      setState(() {
        _currentCurrency = value;
        _isCurrencyUpdating = true;
      });

      await budgetViewModel.onCurrencyChanged(value);
      await _settingsService.updateCurrency(value);

      if (mounted) {
        setState(() {
          _isCurrencyUpdating = false;
        });

        SnackbarUtils.showSuccess(
          context,
          'Currency set to $value. The current month budget was converted; older budgets keep their currencies.',
          duration: const Duration(seconds: 1),
          floating: false,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _currentCurrency = _settingsService.currency;
          _isCurrencyUpdating = false;
        });

        SnackbarUtils.showError(
          context,
          'Failed to update currency. Check your connection and try again.',
          duration: const Duration(seconds: 1),
          floating: false,
        );
      }
    }
  }

  Future<void> _handleNotificationToggle(bool value) async {
    try {
      setState(() {});

      if (value) {
        if (mounted) {
          SnackbarUtils.showInfo(
            context,
            'Requesting notification permissions...',
            duration: const Duration(seconds: 1),
            floating: false,
          );
        }

        final permissionResult =
            await _permissionHandler.requestPermissionsForFeature(
          PermissionFeature.notifications,
          context,
        );

        if (!permissionResult.isGranted) {
          if (mounted) {
            setState(() {});
            SnackbarUtils.showWarning(
              context,
              'Notification permission was denied: ${permissionResult.message}',
              duration: const Duration(seconds: 2),
              floating: false,
            );
          }
          return;
        }

        await _settingsService.updateNotificationSetting(true);
      } else {
        await _settingsService.updateNotificationSetting(false);

        if (await _permissionHandler
            .hasPermissionsForFeature(PermissionFeature.notifications)) {
          if (mounted) {
            SnackbarUtils.showNeutral(
              context,
              'App notification monitoring disabled. You can also disable system permissions in device settings if desired.',
              duration: const Duration(seconds: 3),
              floating: false,
            );
          }
        }
      }

      if (mounted) {
        if (value) {
          SnackbarUtils.showSuccess(
            context,
            'Notification monitoring enabled',
            duration: const Duration(seconds: 1),
            floating: false,
          );
        } else {
          SnackbarUtils.showNeutral(
            context,
            'Notification monitoring disabled',
            duration: const Duration(seconds: 1),
            floating: false,
          );
        }
      }
    } catch (e) {
      if (_settingsService.allowNotification) {
        await _settingsService.updateNotificationSetting(false);
      }

      if (mounted) {
        setState(() {});
        SnackbarUtils.showError(
          context,
          'Error enabling notifications: $e',
          duration: const Duration(seconds: 2),
          floating: false,
        );
      }
    }
  }

  Future<void> _handleAutoBudgetToggle(bool value) async {
    final previousValue = _settingsService.autoBudget;
    try {
      setState(() {});
      await _settingsService.updateAutoBudgetSetting(value);

      try {
        _backgroundTaskService = di.sl<BackgroundTaskService>();
      } catch (_) {
        await _settingsService.updateAutoBudgetSetting(previousValue);
        throw Exception('Background service is not available');
      }

      try {
        if (value) {
          await _backgroundTaskService.scheduleAutoReallocationTask();
        } else {
          await _backgroundTaskService.cancelAutoReallocationTask();
        }
      } catch (e) {
        await _settingsService.updateAutoBudgetSetting(previousValue);
        rethrow;
      }

      if (mounted) {
        if (value) {
          SnackbarUtils.showSuccess(
            context,
            'Auto budget reallocation enabled. Your budget will be optimized daily.',
            duration: const Duration(seconds: 2),
            floating: false,
          );
        } else {
          SnackbarUtils.showNeutral(
            context,
            'Auto budget reallocation disabled.',
            duration: const Duration(seconds: 1),
            floating: false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {});
        SnackbarUtils.showError(
          context,
          'Failed to update auto budget setting: $e',
          duration: const Duration(seconds: 2),
          floating: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeViewModel = Provider.of<ThemeViewModel>(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        automaticallyImplyLeading: false,
        title: const Text(AppConstants.settingsTitle),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: appColors.borderSubtle),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(top: 12.h),
        children: [
          SettingsSection(
            title: 'Currency & Rates',
            children: [
              Stack(
                children: [
                  DropdownSettingTile<String>(
                    icon: Icons.currency_exchange_rounded,
                    title: 'Currency',
                    subtitle: 'Default currency',
                    isGrouped: true,
                    value: _currentCurrency,
                    items: AppConstants.currencies,
                    onChanged: (value) {
                      if (value != null && !_isCurrencyUpdating) {
                        _updateCurrency(value);
                      }
                    },
                    selectedLabelBuilder: (item) => item,
                    itemLabelBuilder: (item) =>
                        '$item - ${CurrencyFormatter.getCurrencyName(item)}',
                    enabled: !_isCurrencyUpdating,
                  ),
                  if (_isCurrencyUpdating)
                    Positioned.fill(
                      child: AbsorbPointer(
                        absorbing: true,
                        child: Container(
                          color: theme.cardColor.withValues(alpha: 0.72),
                          child: Center(
                            child: SizedBox(
                              width: 20.r,
                              height: 20.r,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ExchangeRateStatusWidget(),
                    SizedBox(height: 8.h),
                    Text(
                      'Rates from Bank Negara Malaysia',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.sp,
                        height: 1.35,
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SettingsSection(
            title: 'Preferences',
            children: [
              SwitchSettingTile(
                icon: Icons.dark_mode_outlined,
                title: 'Dark Theme',
                subtitle: 'Dark appearance',
                isGrouped: true,
                value: themeViewModel.isDarkMode,
                onChanged: (_) => themeViewModel.toggleTheme(),
              ),
              SwitchSettingTile(
                icon: Icons.notifications_outlined,
                title: 'Allow notification',
                subtitle: 'Auto-detect expenses from notifications',
                isGrouped: true,
                value: _settingsService.allowNotification,
                onChanged: _handleNotificationToggle,
              ),
              SwitchSettingTile(
                icon: Icons.auto_awesome_outlined,
                title: 'Auto budget reallocation',
                subtitle: 'Optimize budgets daily with AI',
                isGrouped: true,
                value: _settingsService.autoBudget,
                onChanged: _handleAutoBudgetToggle,
              ),
            ],
          ),
          SettingsSection(
            title: 'Profile & Diagnostics',
            children: [
              SettingTile(
                icon: Icons.psychology_outlined,
                title: 'Financial Profile',
                subtitle: 'Habits & AI preferences',
                isGrouped: true,
                onTap: () => NavigationHelper.navigateToFinancialProfile(context),
              ),
              SettingTile(
                icon: Icons.notifications_active_outlined,
                title: 'Notification Test Center',
                subtitle: 'Test notification detection',
                isGrouped: true,
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      child: const NotificationTestScreen(),
                      type: TransitionType.smoothSlideRight,
                      settings:
                          const RouteSettings(name: Routes.notificationTest),
                    ),
                  );
                },
              ),
            ],
          ),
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
        backgroundColor: colorScheme.primary,
        shape: const CircleBorder(),
        enableFeedback: true,
        reactToRouteChange: true,
        child: Icon(Icons.add_rounded, color: colorScheme.onPrimary),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomNavBar(
        currentIndex: 3,
        onTap: (idx) {},
      ),
    );
  }
}
