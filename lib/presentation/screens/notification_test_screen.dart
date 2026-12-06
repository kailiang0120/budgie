import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:io';

import '../../data/infrastructure/services/notification_service.dart';
import '../../data/infrastructure/services/notification_listener_service.dart';
import '../../data/infrastructure/services/permission_handler_service.dart';
import '../../data/infrastructure/services/settings_service.dart';
import '../../domain/services/expense_extraction_service.dart';
import '../../data/models/expense_detection_models.dart';
import '../../di/injection_container.dart' as di;
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/snackbar_utils.dart';
import '../widgets/custom_card.dart';
import '../widgets/submit_button.dart';

/// Test screen for notification processing and expense detection
class NotificationTestScreen extends StatefulWidget {
  const NotificationTestScreen({super.key});

  @override
  State<NotificationTestScreen> createState() => _NotificationTestScreenState();
}

class _NotificationTestScreenState extends State<NotificationTestScreen> {
  // Services
  final _notificationService = di.sl<NotificationService>();
  final _listenerService = di.sl<NotificationListenerService>();
  final _permissionHandler = di.sl<PermissionHandlerService>();
  late final ExpenseExtractionDomainService _extractionService;

  // State
  bool _isLoading = false;
  String _status = 'Ready to test expense detection';
  bool _isListening = false;
  bool _isServiceHealthy = false;

  // Enhanced state tracking
  bool _isInitialized = false;
  bool _hasBasicPermission = false;
  bool _hasListenerPermission = false;
  bool _isServiceEnabled = false;
  String _listenerState = 'Unknown';

  // Settings state
  bool _notificationSettingEnabled = false;

  // Logs
  final List<String> _logs = [];
  final ScrollController _logScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    try {
      _extractionService = di.sl<ExpenseExtractionDomainService>();
    } catch (_) {
      debugPrint('NotificationTestScreen: Failed to initialize services');
      _addLog('❌ Service initialization failed');
    }
    _checkServiceHealth();
    _setupNotificationListener();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh state when screen becomes visible
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshListenerState();
      }
    });
  }

  @override
  void dispose() {
    _listenerService.setNotificationCallback((_, __, ___, ____, _____) {});
    _logScrollController.dispose();
    super.dispose();
  }

  Future<void> _setupNotificationListener() async {
    _listenerService.setNotificationCallback(
        (title, content, packageName, timestamp, eventId) {
      _addLog(
          '🔔 Notification received: $title - $content (from $packageName)');

      // Run the full classification and extraction pipeline
      _processReceivedNotification(title, content, packageName);
    });
  }

  /// Process received notification through the full expense detection pipeline
  Future<void> _processReceivedNotification(
      String notifTitle, String notifContent, String? packageName) async {
    try {
      _addLog('🔍 Starting expense detection pipeline...');
      final source = packageName ?? 'test_notification';

      final isExpense = await _extractionService.classifyNotification(
        title: notifTitle,
        content: notifContent,
        source: source,
        packageName: packageName,
      );

      if (!isExpense) {
        _addLog('ℹ️ Not classified as expense');
        return;
      }

      final result = await _extractionService.extractExpenseDetails(
        title: notifTitle,
        content: notifContent,
        source: source,
        packageName: packageName,
      );

      if (result != null) {
        await _logAndRecordExtraction(
          result: result,
          title: notifTitle,
          content: notifContent,
          source: source,
          packageName: packageName ?? 'unknown',
        );
      } else {
        _addLog('ℹ️ No expense details extracted.');
      }
    } catch (_) {
      _addLog('❌ Pipeline processing failed');
    }
  }

  /// Log the extraction result (notification is already sent by ExpenseExtractionDomainService).
  Future<void> _logAndRecordExtraction({
    required ExpenseExtractionResult result,
    required String title,
    required String content,
    required String source,
    required String packageName,
  }) async {
    _addLog('✅ Expense extracted (details redacted for privacy)');
    _addLog('📊 Extraction completed successfully');

    if (!mounted) return;
    setState(() => _status = 'Expense extracted successfully!');
  }

  Future<void> _checkServiceHealth() async {
    setState(() => _isLoading = true);

    try {
      _addLog('🔍 Checking service health...');

      // Check notification setting from SettingsService
      try {
        final settingsService = di.sl<SettingsService>();
        _notificationSettingEnabled = settingsService.allowNotification;
        _addLog(
            '⚙️ Notification Setting: ${_notificationSettingEnabled ? '✅ Enabled' : '❌ Disabled'}');
      } catch (_) {
        _addLog('❌ Error checking notification setting');
        _notificationSettingEnabled = false;
      }

      // Check if extraction service is available
      bool extractionServiceHealthy = false;
      try {
        await _extractionService.initialize();
        extractionServiceHealthy = _extractionService.isInitialized;
        _addLog(
            '🤖 ExpenseExtractionDomainService: ${extractionServiceHealthy ? '✅ Ready' : '❌ Failed'}');
      } catch (_) {
        _addLog('❌ ExpenseExtractionDomainService initialization failed');
      }

      // Check notification service
      try {
        await _notificationService.initialize();
        _addLog('📱 Notification Service: ✅ Initialized');
      } catch (_) {
        _addLog('❌ Notification Service failed');
      }

      // Check listener service status (SettingsService handles the rest)
      try {
        await _listenerService.initialize(
          settingsService: di.sl<SettingsService>(),
        );
        _addLog('🔔 Listener Service: ✅ Initialized');

        // Get detailed health status
        final healthStatus = await _listenerService.getHealthStatus();
        _addLog('📊 Listener Health Status: $healthStatus');

        // Update state from the reliable health status map
        _isInitialized = healthStatus['isInitialized'] ?? false;
        _isListening = healthStatus['isActuallyListening'] ?? false;
        _hasBasicPermission = healthStatus['hasBasicPermission'] ?? false;
        _hasListenerPermission = healthStatus['hasListenerPermission'] ?? false;
        _isServiceEnabled = healthStatus['isServiceEnabled'] ?? false;

        // Determine listener state based on the new, reliable data
        _determineListenerState();

        setState(() {
          _isServiceHealthy = extractionServiceHealthy;
          _status = _getDetailedStatusMessage();
        });

        _addLog('✅ Service health check completed');
        _addLog('📋 Final Status: $_status');
      } catch (_) {
        _addLog('❌ Listener Service failed');
      }

      setState(() {
        _isServiceHealthy = extractionServiceHealthy;
        _isListening = _listenerService.isListening;
        _isInitialized = _listenerService.isInitialized;
        _status = _getDetailedStatusMessage();
      });

      _addLog('✅ Service health check completed');
      _addLog('📋 Final Status: $_status');
    } catch (_) {
      _addLog('❌ Error checking service health');
      setState(() => _status = 'Error initializing services');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Check if notification service is enabled at system level
  Future<bool> _checkNotificationServiceEnabled() async {
    try {
      if (Platform.isAndroid) {
        const platform = MethodChannel('com.kai.budgie/notification_listener');
        final result =
            await platform.invokeMethod<bool>('isNotificationServiceEnabled');
        return result ?? false;
      }
      return true; // Non-Android platforms don't need this
    } catch (_) {
      _addLog('❌ Error checking notification service enabled');
      return false;
    }
  }

  /// Determine the current listener state based on all checks
  void _determineListenerState() {
    // Update the listening state from the service to ensure accuracy
    _isListening = _listenerService.isListening;

    if (!_isInitialized) {
      _listenerState = 'Not Initialized';
    } else if (!_hasBasicPermission) {
      _listenerState = 'No Basic Permission';
    } else if (!_hasListenerPermission) {
      _listenerState = 'No Listener Permission';
    } else if (!_isServiceEnabled) {
      _listenerState = 'Service Not Enabled';
    } else if (!_isListening) {
      _listenerState = 'Not Listening';
    } else {
      _listenerState = 'Active & Listening';
    }

    _addLog('🎯 Listener State: $_listenerState');
    _addLog(
        '📊 Detailed State - Initialized: $_isInitialized, Listening: $_isListening, Basic: $_hasBasicPermission, Listener: $_hasListenerPermission, Service: $_isServiceEnabled');
  }

  /// Get detailed status message
  String _getDetailedStatusMessage() {
    if (!_notificationSettingEnabled) {
      return 'Notification setting is disabled - enable in Settings screen';
    }

    if (!_isServiceHealthy) {
      return 'Pipeline unavailable - check service initialization';
    }

    if (!_hasBasicPermission) {
      return 'Basic notification permission required';
    }

    if (!_hasListenerPermission) {
      return 'Notification listener permission required';
    }

    if (!_isServiceEnabled) {
      return 'Notification service not enabled in system settings';
    }

    if (!_isListening) {
      return 'Listener not started - use Start Listener button';
    }

    return 'All systems ready - listening for notifications';
  }

  Future<void> _startStopListener() async {
    // Check if notification setting is enabled
    if (!_notificationSettingEnabled) {
      _addLog('❌ Cannot start listener - notification setting is disabled');
      _addLog('💡 Please enable notification setting in Settings screen first');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Always initialize the listener service before starting
      await _listenerService.initialize(
        settingsService: di.sl<SettingsService>(),
      );
      if (_isListening) {
        _addLog('🛑 Stopping notification listener...');
        await _listenerService.stopListening();
        setState(() => _isListening = false);
        _addLog('✅ Notification listener stopped');
      } else {
        _addLog('▶️ Starting notification listener...');

        // Check permissions before starting
        if (!_hasBasicPermission || !_hasListenerPermission) {
          _addLog('⚠️ Insufficient permissions - requesting permissions first');
          await _requestPermissions();
          // Re-check permissions after request
          await _checkServiceHealth();
        }

        final success = await _listenerService.startListening();
        setState(() => _isListening = success);

        if (success) {
          _addLog('✅ Notification listener started successfully');
          _addLog('🔔 Now listening for notifications in background');
        } else {
          _addLog(
              '❌ Failed to start listener - check permissions and service status');
        }
      }

      // Update state after operation
      _determineListenerState();
    } catch (_) {
      _addLog('❌ Error toggling listener');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Force refresh the listener state specifically
  Future<void> _refreshListenerState() async {
    setState(() => _isLoading = true);

    try {
      _addLog('🔄 Force refreshing listener state...');

      // Re-check all listener-related states
      _hasBasicPermission =
          await _permissionHandler.hasNotificationPermission();
      _hasListenerPermission =
          await _permissionHandler.hasNotificationListenerPermission();
      _isServiceEnabled = await _checkNotificationServiceEnabled();

      // Force update the listening state from the service
      _isListening = _listenerService.isListening;
      _isInitialized = _listenerService.isInitialized;

      // Determine the current state
      _determineListenerState();

      setState(() {
        _status = _getDetailedStatusMessage();
      });

      _addLog('✅ Listener state refresh completed');
    } catch (_) {
      _addLog('❌ Error refreshing listener state');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _requestPermissions() async {
    setState(() => _isLoading = true);

    try {
      _addLog('🔐 Requesting comprehensive notification permissions...');

      final result = await _permissionHandler.requestPermissionsForFeature(
        PermissionFeature.notifications,
        context,
      );

      setState(() => _status = 'Permission request completed');
      _addLog(
          '📋 Permission result: ${result.isGranted ? 'granted' : 'not granted'}');

      if (result.isGranted) {
        _addLog('✅ All notification permissions granted');
        _addLog('🔄 Re-checking service status...');
        await _checkServiceHealth();
      } else {
        _addLog('❌ Some permissions were denied');
        _addLog(
            '💡 You may need to manually enable notification access in system settings');
      }
    } catch (_) {
      _addLog('❌ Error requesting permissions');
      setState(() => _status = 'Permission error');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _addLog(String log) {
    if (!mounted) return; // Prevent setState after dispose

    setState(() {
      _logs.add('[${DateTime.now().toString().substring(11, 19)}] $log');

      // Keep only last 50 logs
      if (_logs.length > 50) {
        _logs.removeAt(0);
      }
    });

    // Auto-scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _logScrollController.hasClients) {
        _logScrollController.animateTo(
          _logScrollController.position.maxScrollExtent,
          duration: AppConstants.animationDurationShort,
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearLogs() {
    setState(() {
      _logs.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Expense Detection Test',
          style: TextStyle(
            fontSize: AppConstants.textSizeXLarge.sp,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.titleMedium?.color,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, size: AppConstants.iconSizeMedium.sp),
            onPressed: _checkServiceHealth,
            tooltip: 'Refresh Status',
          ),
        ],
        elevation: AppConstants.elevationSmall,
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingLarge.h),
                  Text(
                    'Loading...',
                    style: TextStyle(
                      fontSize: AppConstants.textSizeMedium.sp,
                      color: context.appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: AppConstants.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInfoCard(),
                  SizedBox(height: AppConstants.spacingLarge.h),
                  _buildDetailedStatusCard(),
                  SizedBox(height: AppConstants.spacingLarge.h),
                  _buildServiceControlCard(),
                  SizedBox(height: AppConstants.spacingLarge.h),
                  _buildLogCard(),
                  SizedBox(height: AppConstants.bottomPaddingWithNavBar.h),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoCard() {
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;

    return CustomCard.withTitle(
      title: 'Expense Detection Test Overview',
      icon: Icons.info_outline,
      iconColor: colorScheme.primary,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Test the notification-based expense detection system:',
            style: TextStyle(
              fontSize: AppConstants.textSizeMedium.sp,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          ...[
            '• Test classification and extraction pipeline',
            '• Monitor notification listening service',
            '• View detailed processing logs',
            '• Extract: Amount, Merchant, Currency, Payment Method',
          ].map((item) => Padding(
                padding: EdgeInsets.only(bottom: AppConstants.spacingXSmall.h),
                child: Text(
                  item,
                  style: TextStyle(
                    fontSize: AppConstants.textSizeSmall.sp,
                    color: appColors.textSecondary,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildDetailedStatusCard() {
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;

    return CustomCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Detailed System Status',
                  style: TextStyle(
                    fontSize: AppConstants.textSizeLarge.sp,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              SubmitButton(
                text: AppConstants.refreshButtonText,
                icon: Icons.refresh,
                isLoading: false,
                height: AppConstants.componentHeightSmall,
                borderRadius: AppConstants.borderRadiusMedium,
                onPressed: _checkServiceHealth,
              ),
            ],
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          _buildStatusRow('Current Status', _status),
          SizedBox(height: AppConstants.spacingSmall.h),
          _buildStatusRow(
            'Notification Setting',
            _notificationSettingEnabled ? 'Enabled' : 'Disabled',
            _notificationSettingEnabled ? appColors.success : colorScheme.error,
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          _buildStatusRow(
            'Detection Models',
            _isServiceHealthy ? 'Ready' : 'Unavailable',
            _isServiceHealthy ? appColors.success : colorScheme.error,
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          _buildStatusRow(
            'Service Initialized',
            _isInitialized ? 'Yes' : 'No',
            _isInitialized ? appColors.success : appColors.warning,
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          _buildStatusRow(
            'Basic Permission',
            _hasBasicPermission ? 'Granted' : 'Denied',
            _hasBasicPermission ? appColors.success : colorScheme.error,
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          _buildStatusRow(
            'Listener Permission',
            _hasListenerPermission ? 'Granted' : 'Denied',
            _hasListenerPermission ? appColors.success : colorScheme.error,
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          _buildStatusRow(
            'Service Enabled',
            _isServiceEnabled ? 'Yes' : 'No',
            _isServiceEnabled ? appColors.success : colorScheme.error,
          ),
          SizedBox(height: AppConstants.spacingSmall.h),
          _buildStatusRow(
            'Listener State',
            _listenerState,
            _getListenerStateColor(context),
          ),
        ],
      ),
    );
  }

  Color _getListenerStateColor(BuildContext context) {
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;
    switch (_listenerState) {
      case 'Active & Listening':
        return appColors.success;
      case 'Not Listening':
        return appColors.warning;
      case 'Service Not Enabled':
      case 'No Listener Permission':
      case 'No Basic Permission':
        return colorScheme.error;
      case 'Not Initialized':
      default:
        return appColors.textMuted;
    }
  }

  Widget _buildStatusRow(String label, String value, [Color? valueColor]) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(
              fontSize: AppConstants.textSizeSmall.sp,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: TextStyle(
              fontSize: AppConstants.textSizeSmall.sp,
              color:
                  valueColor ?? Theme.of(context).textTheme.bodyMedium?.color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceControlCard() {
    final appColors = context.appColors;

    return CustomCard.withTitle(
      title: 'Service Controls',
      margin: EdgeInsets.zero,
      child: Row(
        children: [
          Expanded(
            child: SubmitButton(
              text: 'Request Permissions',
              icon: Icons.security,
              isLoading: false,
              color: appColors.info,
              foregroundColor: appColors.onInfo,
              borderRadius: AppConstants.borderRadiusMedium,
              height: AppConstants.componentHeightStandard,
              onPressed: _requestPermissions,
            ),
          ),
          SizedBox(width: AppConstants.spacingMedium.w),
          Expanded(
            child: SubmitButton(
              text: _notificationSettingEnabled
                  ? (_isListening ? 'Stop Listener' : 'Start Listener')
                  : 'Setting Disabled',
              icon: _isListening ? Icons.stop : Icons.play_arrow,
              isLoading: false,
              enabled: _notificationSettingEnabled,
              color: _notificationSettingEnabled
                  ? (_isListening ? appColors.warning : appColors.success)
                  : appColors.textMuted,
              foregroundColor: _notificationSettingEnabled
                  ? (_isListening ? appColors.onWarning : appColors.onSuccess)
                  : Theme.of(context).colorScheme.onPrimary,
              borderRadius: AppConstants.borderRadiusMedium,
              height: AppConstants.componentHeightStandard,
              onPressed: _startStopListener,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogCard() {
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;

    return CustomCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Operation Logs',
                style: TextStyle(
                  fontSize: AppConstants.textSizeLarge.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.copy, size: AppConstants.iconSizeSmall.sp),
                    onPressed: () {
                      final text = _logs.join('\n');
                      Clipboard.setData(ClipboardData(text: text));
                      SnackbarUtils.showInfo(
                        context,
                        'Logs copied to clipboard',
                        duration: AppConstants.animationDurationMedium,
                        floating: false,
                      );
                    },
                    tooltip: 'Copy logs',
                    constraints: const BoxConstraints(),
                  ),
                  SizedBox(width: AppConstants.spacingSmall.w),
                  IconButton(
                    icon:
                        Icon(Icons.clear, size: AppConstants.iconSizeSmall.sp),
                    onPressed: _clearLogs,
                    tooltip: 'Clear logs',
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          Container(
            height: 200.h,
            decoration: BoxDecoration(
              color: appColors.logSurface,
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusMedium.r),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Padding(
              padding: AppConstants.containerPaddingMedium,
              child: _logs.isEmpty
                  ? Center(
                      child: Text(
                        'No logs yet. Start testing to see operations.',
                        style: TextStyle(
                          color: appColors.textSecondary,
                          fontSize: AppConstants.textSizeSmall.sp,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _logScrollController,
                      itemCount: _logs.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: EdgeInsets.only(
                              bottom: AppConstants.spacingXSmall.h),
                          child: Text(
                            _logs[index],
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: AppConstants.textSizeXSmall.sp,
                              color: appColors.logText,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
