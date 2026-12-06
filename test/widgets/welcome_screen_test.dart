import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:budgie/core/constants/routes.dart';
import 'package:budgie/data/infrastructure/services/permission_handler_service.dart';
import 'package:budgie/data/infrastructure/services/settings_service.dart';
import 'package:budgie/di/injection_container.dart' as di;
import 'package:budgie/presentation/screens/welcome_screen.dart';
import 'package:budgie/presentation/utils/app_theme.dart';
import '../helpers/test_fakes.dart';

void main() {
  late FakePermissionHandlerService permissionHandler;
  late SettingsService settingsService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();

    permissionHandler = FakePermissionHandlerService(
      basicNotificationGranted: false,
      listenerPermissionGranted: false,
      requestGranted: true,
    );
    settingsService = SettingsService(
      storage: FakeSettingsStorage(),
      permissionHandler: permissionHandler,
      notificationListenerService: FakeNotificationListenerService(),
      initializeExpenseExtraction: () async {},
    );
    await settingsService.loadPersistedSettings();

    di.sl.registerSingleton<PermissionHandlerService>(permissionHandler);
    di.sl.registerSingleton<SettingsService>(settingsService);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget buildApp() {
    return ScreenUtilInit(
      designSize: const Size(430, 952),
      minTextAdapt: true,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.getLightTheme(context),
        darkTheme: AppTheme.getDarkTheme(context),
        home: const WelcomeScreen(),
        routes: {
          Routes.home: (_) => const Scaffold(body: Text('HomeDestination')),
        },
      ),
    );
  }

  group('WelcomeScreen', () {
    testWidgets(
        'walks through 4 pages, only shows Notifications permission, persists welcome_completed, and navigates home',
        (tester) async {
      tester.view.physicalSize = const Size(430, 952);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildApp());
      await tester.pump(const Duration(milliseconds: 500));

      // Page 1 -> 2 -> 3 -> 4 (Permissions page)
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Only Notifications permission should be shown (no Storage/Camera/Location)
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Storage'), findsNothing);
      expect(find.text('Camera'), findsNothing);
      expect(find.text('Location'), findsNothing);

      // Grant all remaining triggers Notifications permission only
      await tester.tap(find.text('Grant All Remaining'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        permissionHandler.requestedFeatures,
        [PermissionFeature.notifications],
      );

      // Final button 'Get Started' completes onboarding
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('welcome_completed'), isTrue);
      expect(find.text('HomeDestination'), findsOneWidget);
    });
  });
}
