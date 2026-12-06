import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/routes.dart';
import '../../data/infrastructure/services/permission_handler_service.dart';
import '../../data/infrastructure/services/settings_service.dart';
import '../../di/injection_container.dart' as di;
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/snackbar_utils.dart';
import '../widgets/custom_card.dart';
import '../widgets/responsive_logo.dart';
import '../widgets/status_badge.dart';
import '../widgets/submit_button.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _animationController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  int _currentPage = 0;
  final int _totalPages = 4;
  bool _isPermissionRequesting = false;

  final Map<String, bool> _permissionRequestStates = {
    'Notifications': false,
  };

  final Map<String, Map<String, dynamic>> _permissionStatus = {
    'Notifications': {
      'granted': false,
      'description': 'Detect expenses from SMS and notifications automatically',
      'icon': Icons.notifications_outlined,
      'required': true,
      'available': true,
    },
  };

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _checkInitialPermissions();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: AppConstants.animationDurationMedium,
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: AppConstants.animationDurationLong,
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _fadeController.forward();
    _animationController.forward();
  }

  Future<void> _checkInitialPermissions() async {
    final permissionService = di.sl<PermissionHandlerService>();

    final notifications = await permissionService
        .hasPermissionsForFeature(PermissionFeature.notifications);

    if (mounted) {
      setState(() {
        final notificationStatus = _permissionStatus['Notifications'];
        if (notificationStatus != null) {
          notificationStatus['granted'] = notifications;
        }
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _fadeController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: AppConstants.animationDurationMedium,
        curve: Curves.easeInOut,
      );
    } else {
      _completeWelcome();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: AppConstants.animationDurationMedium,
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _completeWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('welcome_completed', true);

    await _updateSettingsBasedOnPermissions();

    if (mounted) {
      Navigator.of(context).pushReplacementNamed(Routes.home);
    }
  }

  Future<void> _requestIndividualPermission(
    BuildContext themedContext,
    String permissionName,
  ) async {
    final permissionStatus = _permissionStatus[permissionName];
    if (permissionStatus == null || permissionStatus['available'] != true) {
      SnackbarUtils.showWarning(
        themedContext,
        '$permissionName feature coming soon! 🚀',
        floating: false,
      );
      return;
    }

    if (_permissionRequestStates[permissionName] == true) return;

    setState(() {
      _permissionRequestStates[permissionName] = true;
    });

    final permissionService = di.sl<PermissionHandlerService>();
    bool granted = false;

    try {
      switch (permissionName) {
        case 'Notifications':
          final result = await permissionService.requestPermissionsForFeature(
            PermissionFeature.notifications,
            themedContext,
          );
          granted = result.isGranted;
          break;
      }

      if (mounted) {
        setState(() {
          permissionStatus['granted'] = granted;
          _permissionRequestStates[permissionName] = false;
        });

        if (granted && themedContext.mounted) {
          SnackbarUtils.showSuccess(
            themedContext,
            '$permissionName permission granted ✓',
            floating: false,
          );
        }
      }
    } catch (e) {
      debugPrint('WelcomeScreen: Error requesting permission');
      if (mounted) {
        setState(() {
          _permissionRequestStates[permissionName] = false;
        });
      }
    }
  }

  Future<void> _requestAllRemainingPermissions(
      BuildContext themedContext) async {
    setState(() {
      _isPermissionRequesting = true;
    });

    final ungranted = _permissionStatus.entries
        .where((entry) =>
            !entry.value['granted'] && entry.value['available'] == true)
        .map((entry) => entry.key)
        .toList();

    for (final permissionName in ungranted) {
      if (!mounted || !themedContext.mounted) break;
      await _requestIndividualPermission(themedContext, permissionName);
      await Future.delayed(const Duration(milliseconds: 500));
    }

    if (mounted) {
      setState(() {
        _isPermissionRequesting = false;
      });
    }
  }

  Future<void> _updateSettingsBasedOnPermissions() async {
    try {
      final settingsService = di.sl<SettingsService>();
      final hasNotifications =
          _permissionStatus['Notifications']?['granted'] as bool? ?? false;

      if (hasNotifications != settingsService.allowNotification) {
        await settingsService.updateNotificationSetting(hasNotifications);
      }
    } catch (e) {
      debugPrint('WelcomeScreen: Error updating settings based on permissions');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.getDarkTheme(context),
      child: Builder(
        builder: (themedContext) {
          final theme = Theme.of(themedContext);
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: SafeArea(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    children: [
                      _buildProgressIndicator(themedContext),
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          onPageChanged: (index) {
                            setState(() {
                              _currentPage = index;
                            });
                          },
                          children: [
                            _buildWelcomePage(themedContext),
                            _buildFeaturePage(themedContext),
                            _buildAutoBalancingPage(themedContext),
                            _buildPermissionsPage(themedContext),
                          ],
                        ),
                      ),
                      _buildNavigationButtons(themedContext),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressIndicator(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: AppConstants.screenPadding,
      child: Row(
        children: List.generate(_totalPages, (index) {
          return Expanded(
            child: Container(
              height: 4.h,
              margin: EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXSmall.w),
              decoration: BoxDecoration(
                color: index <= _currentPage
                    ? colorScheme.primary
                        .withAlpha((255 * AppConstants.opacityHigh).toInt())
                    : theme.cardColor,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildWelcomePage(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: AppConstants.screenPadding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - AppConstants.spacingXXLarge.h)
                .clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
          const ResponsiveLogo(
            heroTag: 'welcome_logo',
            logoSize: LogoSize.medium,
            showShadow: false,
          ),
          SizedBox(height: AppConstants.spacingXXLarge.h),
          Text(
            'Welcome to Budgie',
            style: TextStyle(
              fontSize: AppConstants.textSizeHuge.sp,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          Text(
            'Your intelligent budget companion that helps you track, analyze, and optimize your spending habits effortlessly.',
            style: TextStyle(
              fontSize: AppConstants.textSizeLarge.sp,
              color: appColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingXXLarge.h),
          CustomCard(
            margin: EdgeInsets.zero,
            elevation: 0,
            border: Border.all(
              color: colorScheme.primary
                  .withAlpha((255 * AppConstants.opacityMedium).toInt()),
              width: 1,
            ),
            child: Column(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  size: AppConstants.iconSizeLarge.sp,
                  color: colorScheme.primary,
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                Text(
                  'Smart Financial Management',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeLarge.sp,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: AppConstants.spacingSmall.h),
                Text(
                  'Get insights, track expenses automatically, and stay within budget with our intelligent features.',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeMedium.sp,
                    color: appColors.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);
  }

  Widget _buildFeaturePage(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final features = [
      {
        'icon': Icons.receipt_long_outlined,
        'title': 'Expense Tracking',
        'description':
            'Automatically detect and categorize your expenses from notifications'
      },
      {
        'icon': Icons.analytics_outlined,
        'title': 'Smart Analytics',
        'description':
            'Get detailed insights about your spending patterns and trends'
      },
      {
        'icon': Icons.account_balance_outlined,
        'title': 'Budget Management',
        'description':
            'Set budgets and get reallocation suggestions when you\'re overspending'
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: AppConstants.screenPadding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - AppConstants.spacingXXLarge.h)
                .clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Key Features',
            style: TextStyle(
              fontSize: AppConstants.textSizeHuge.sp,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingXLarge.h),
          Text(
            'Discover what makes Budgie your perfect financial companion',
            style: TextStyle(
              fontSize: AppConstants.textSizeLarge.sp,
              color: appColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingXXLarge.h),
          ...features.map((feature) => CustomCard(
                elevation: 0,
                border: Border.all(
                  color: colorScheme.primary
                      .withAlpha((255 * AppConstants.opacityMedium).toInt()),
                  width: 1,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: AppConstants.containerPaddingMedium,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withAlpha(
                            (255 * AppConstants.opacityOverlay).toInt()),
                        borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium.r),
                      ),
                      child: Icon(
                        feature['icon'] as IconData,
                        size: AppConstants.iconSizeLarge.sp,
                        color: colorScheme.primary,
                      ),
                    ),
                    SizedBox(width: AppConstants.spacingLarge.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature['title'] as String,
                            style: TextStyle(
                              fontSize: AppConstants.textSizeLarge.sp,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          SizedBox(height: AppConstants.spacingSmall.h),
                          Text(
                            feature['description'] as String,
                            style: TextStyle(
                              fontSize: AppConstants.textSizeMedium.sp,
                              color: appColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    ),
  ),
);
  }

  Widget _buildAutoBalancingPage(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: AppConstants.screenPadding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - AppConstants.spacingXXLarge.h)
                .clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
          SizedBox(
            width: 200.w,
            height: 150.h,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 100.sp,
                  color: appColors.warning,
                ),
                SizedBox(height: AppConstants.spacingSmall.h),
              ],
            ),
          ),
          SizedBox(height: AppConstants.spacingXXLarge.h),
          Text(
            'Auto-Rebalancing Budget',
            style: TextStyle(
              fontSize: AppConstants.textSizeHuge.sp,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          Text(
            'Let Budgie intelligently adjust your budget based on your spending patterns and financial goals.',
            style: TextStyle(
              fontSize: AppConstants.textSizeLarge.sp,
              color: appColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingXXLarge.h),
          CustomCard(
            margin: EdgeInsets.zero,
            elevation: 0,
            border: Border.all(
              color: appColors.success
                  .withAlpha((255 * AppConstants.opacityMedium).toInt()),
              width: 1,
            ),
            child: Column(
              children: [
                Icon(
                  Icons.trending_up,
                  size: AppConstants.iconSizeLarge.sp,
                  color: appColors.success,
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                Text(
                  'Smart Optimization',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeLarge.sp,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: AppConstants.spacingSmall.h),
                Text(
                  '• Analyze spending patterns\n• Suggest budget adjustments\n• Optimize category allocations\n• Achieve financial goals faster',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeMedium.sp,
                    color: appColors.textSecondary,
                    height: 1.6,
                  ),
                  textAlign: TextAlign.left,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);
  }

  Widget _buildPermissionsPage(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    final availablePermissions = _permissionStatus.entries
        .where((entry) => entry.value['available'] as bool)
        .toList();
    final grantedCount = availablePermissions
        .where((entry) => entry.value['granted'] as bool)
        .length;
    final totalCount = availablePermissions.length;
    final requiredCount = availablePermissions
        .where((entry) => entry.value['required'] as bool)
        .length;
    final grantedRequiredCount = availablePermissions
        .where((entry) =>
            entry.value['required'] as bool && entry.value['granted'] as bool)
        .length;

    return Padding(
      padding: AppConstants.screenPadding,
      child: Column(
        children: [
          Text(
            'Permissions Setup',
            style: TextStyle(
              fontSize: AppConstants.textSizeHuge.sp,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          CustomCard(
            margin: EdgeInsets.zero,
            elevation: 0,
            border: Border.all(
              color: colorScheme.primary
                  .withAlpha((255 * AppConstants.opacityMedium).toInt()),
              width: 1,
            ),
            child: Row(
              children: [
                Container(
                  width: 50.w,
                  height: 50.h,
                  decoration: BoxDecoration(
                    color: grantedRequiredCount == requiredCount
                        ? appColors.success
                        : colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    grantedRequiredCount == requiredCount
                        ? Icons.check_circle
                        : Icons.shield_outlined,
                    color: grantedRequiredCount == requiredCount
                        ? appColors.onSuccess
                        : colorScheme.onPrimary,
                    size: AppConstants.iconSizeMedium.sp,
                  ),
                ),
                SizedBox(width: AppConstants.spacingLarge.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$grantedCount of $totalCount permissions granted',
                        style: TextStyle(
                          fontSize: AppConstants.textSizeLarge.sp,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '$grantedRequiredCount of $requiredCount required permissions',
                        style: TextStyle(
                          fontSize: AppConstants.textSizeMedium.sp,
                          color: appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          Text(
            'Tap each permission to grant access. Don\'t worry - you can change these later in settings!',
            style: TextStyle(
              fontSize: AppConstants.textSizeMedium.sp,
              color: appColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.spacingXLarge.h),
          Expanded(
            child: ListView(
              children: _permissionStatus.entries.map((entry) {
                final String permissionName = entry.key;
                final Map<String, dynamic> permissionData = entry.value;
                final bool isGranted = permissionData['granted'] as bool;
                final String description =
                    permissionData['description'] as String;
                final IconData icon = permissionData['icon'] as IconData;
                final bool isRequired = permissionData['required'] as bool;
                final Color permissionColor = colorScheme.primary;
                final bool isAvailable = permissionData['available'] as bool;
                final bool isRequesting =
                    _permissionRequestStates[permissionName] == true;

                return CustomCard(
                  margin:
                      EdgeInsets.only(bottom: AppConstants.spacingMedium.h),
                  elevation: 0,
                  onTap: isGranted || isRequesting || !isAvailable
                      ? null
                      : () => _requestIndividualPermission(
                          context, permissionName),
                  border: Border.all(
                    color: isGranted
                        ? appColors.success
                        : (!isAvailable
                            ? appColors.textSecondary.withAlpha(
                                (255 * AppConstants.opacityLow).toInt())
                            : (isRequired
                                ? permissionColor.withAlpha(
                                    (255 * AppConstants.opacityMedium).toInt())
                                : appColors.textSecondary.withAlpha(
                                    (255 * AppConstants.opacityMedium)
                                        .toInt()))),
                    width: isGranted ? 2 : 1,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50.w,
                        height: 50.h,
                        decoration: BoxDecoration(
                          color: isGranted
                              ? appColors.success
                              : (!isAvailable
                                  ? appColors.textSecondary.withAlpha(
                                      (255 * AppConstants.opacityLow).toInt())
                                  : (isRequesting
                                      ? permissionColor.withAlpha(
                                          (255 * AppConstants.opacityMedium)
                                              .toInt())
                                      : permissionColor.withAlpha(
                                          (255 * AppConstants.opacityOverlay)
                                              .toInt()))),
                          borderRadius: BorderRadius.circular(
                              AppConstants.borderRadiusMedium.r),
                        ),
                        child: isRequesting
                            ? SizedBox(
                                width: 20.w,
                                height: 20.h,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      permissionColor),
                                ),
                              )
                            : Icon(
                                isGranted
                                    ? Icons.check_circle
                                    : (!isAvailable
                                        ? Icons.schedule
                                        : icon),
                                color: isGranted
                                    ? appColors.onSuccess
                                    : (!isAvailable
                                        ? appColors.textSecondary
                                        : permissionColor),
                                size: AppConstants.iconSizeMedium.sp,
                              ),
                      ),
                      SizedBox(width: AppConstants.spacingLarge.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    permissionName,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: AppConstants.textSizeLarge.sp,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                SizedBox(width: AppConstants.spacingSmall.w),
                                StatusBadge(
                                  label: !isAvailable
                                      ? 'Coming Soon'
                                      : (isRequired ? 'Required' : 'Optional'),
                                  color: !isAvailable
                                      ? appColors.textSecondary
                                      : (isRequired
                                          ? appColors.warning
                                          : appColors.textSecondary),
                                  compact: true,
                                ),
                              ],
                            ),
                            SizedBox(height: AppConstants.spacingSmall.h),
                            Text(
                              description,
                              style: TextStyle(
                                fontSize: AppConstants.textSizeMedium.sp,
                                color: appColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            if (isGranted) ...[
                              SizedBox(height: AppConstants.spacingSmall.h),
                              Row(
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: AppConstants.iconSizeSmall.sp,
                                    color: appColors.success,
                                  ),
                                  SizedBox(width: 4.w),
                                  Flexible(
                                    child: Text(
                                      'Permission granted',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: AppConstants.textSizeSmall.sp,
                                        color: appColors.success,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ] else if (!isRequesting) ...[
                              SizedBox(height: AppConstants.spacingSmall.h),
                              Row(
                                children: [
                                  Icon(
                                    !isAvailable
                                        ? Icons.schedule_outlined
                                        : Icons.touch_app_outlined,
                                    size: AppConstants.iconSizeSmall.sp,
                                    color: !isAvailable
                                        ? appColors.textSecondary
                                        : permissionColor,
                                  ),
                                  SizedBox(width: 4.w),
                                  Flexible(
                                    child: Text(
                                      !isAvailable
                                          ? 'Feature coming soon'
                                          : 'Tap to grant permission',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: AppConstants.textSizeSmall.sp,
                                        color: !isAvailable
                                            ? appColors.textSecondary
                                            : permissionColor,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!isGranted && !isRequesting)
                        Icon(
                          Icons.arrow_forward_ios,
                          size: AppConstants.iconSizeSmall.sp,
                          color: appColors.textSecondary,
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          if (grantedCount < totalCount) ...[
            SubmitButton(
              text: 'Grant All Remaining',
              isLoading: _isPermissionRequesting,
              onPressed: () => _requestAllRemainingPermissions(context),
            ),
            SizedBox(height: AppConstants.spacingMedium.h),
          ],
          TextButton(
            onPressed: _completeWelcome,
            child: Text(
              grantedRequiredCount == requiredCount
                  ? 'Continue to App'
                  : 'Skip for now',
              style: TextStyle(
                fontSize: AppConstants.textSizeMedium.sp,
                color: grantedRequiredCount == requiredCount
                    ? colorScheme.primary
                    : appColors.textSecondary,
                fontWeight: grantedRequiredCount == requiredCount
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons(BuildContext context) {
    final appColors = context.appColors;

    return Container(
      padding: AppConstants.screenPadding,
      child: Row(
        children: [
          if (_currentPage > 0)
            Expanded(
              child: SubmitButton.outlined(
                text: 'Previous',
                color: appColors.textSecondary,
                borderRadius: AppConstants.borderRadiusXLarge,
                height: 52.0,
                onPressed: _previousPage,
              ),
            ),
          if (_currentPage > 0) SizedBox(width: AppConstants.spacingLarge.w),
          Expanded(
            child: SubmitButton(
              text: _currentPage == _totalPages - 1 ? 'Get Started' : 'Next',
              isLoading: false,
              borderRadius: AppConstants.borderRadiusXLarge,
              height: 52.0,
              onPressed: _nextPage,
            ),
          ),
        ],
      ),
    );
  }
}
