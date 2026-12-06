import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:budgie/data/infrastructure/services/background_task_service.dart';
import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/data/infrastructure/services/permission_handler_service.dart';
import 'package:budgie/data/infrastructure/services/settings_service.dart';
import 'package:budgie/di/injection_container.dart' as di;
import 'package:budgie/presentation/screens/setting_screen.dart';
import 'package:budgie/presentation/utils/app_theme.dart';
import 'package:budgie/presentation/viewmodels/budget_viewmodel.dart';
import 'package:budgie/presentation/viewmodels/theme_viewmodel.dart';
import 'package:budgie/presentation/widgets/exchange_rate_status_widget.dart';
import 'package:budgie/presentation/widgets/setting_tile.dart';
import '../helpers/test_fakes.dart';

class FakeBackgroundTaskService extends Fake
    implements BackgroundTaskService {
  @override
  Future<void> scheduleAutoReallocationTask() async {}

  @override
  Future<void> cancelAutoReallocationTask() async {}
}

class FakeBudgetViewModel extends ChangeNotifier implements BudgetViewModel {
  bool shouldThrowOnCurrencyChange = false;
  final List<String> currencyChanges = [];

  @override
  Future<void> onCurrencyChanged(String newCurrency) async {
    currencyChanges.add(newCurrency);
    if (shouldThrowOnCurrencyChange) {
      throw Exception('Conversion failed');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeSettingsStorage storage;
  late FakePermissionHandlerService permissionHandler;
  late SettingsService settingsService;
  late FakeBudgetViewModel budgetViewModel;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();

    storage = FakeSettingsStorage(initialCurrency: 'MYR');
    permissionHandler = FakePermissionHandlerService(
      basicNotificationGranted: false,
      listenerPermissionGranted: false,
      requestGranted: false,
    );
    settingsService = SettingsService(
      storage: storage,
      permissionHandler: permissionHandler,
      notificationListenerService: FakeNotificationListenerService(),
      initializeExpenseExtraction: () async {},
    );
    await settingsService.loadPersistedSettings();

    final now = DateTime(2026, 12, 6, 10, 0);
    final currencyService = CurrencyConversionService(
      client: MockClient((_) async => http.Response(
            jsonEncode({
              'base_currency': 'MYR',
              'effective_date': '2026-12-06',
              'stale': false,
              'rates': {'USD': 0.25},
            }),
            200,
          )),
      now: () => now,
    );

    di.sl.registerSingleton<SettingsService>(settingsService);
    di.sl.registerSingleton<PermissionHandlerService>(permissionHandler);
    di.sl.registerSingleton<BackgroundTaskService>(FakeBackgroundTaskService());
    di.sl.registerSingleton<CurrencyConversionService>(currencyService);

    budgetViewModel = FakeBudgetViewModel();
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget buildTestApp() {
    return ScreenUtilInit(
      designSize: const Size(430, 952),
      minTextAdapt: true,
      builder: (context, _) => MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => ThemeViewModel(settingsService: settingsService),
          ),
          ChangeNotifierProvider<BudgetViewModel>.value(value: budgetViewModel),
        ],
        child: MaterialApp(
          theme: AppTheme.getLightTheme(context),
          darkTheme: AppTheme.getDarkTheme(context),
          home: const SettingScreen(),
        ),
      ),
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 952);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('SettingScreen', () {
    testWidgets('renders core tiles without legacy Sync, Export, or Biometric tiles',
        (tester) async {
      configureViewport(tester);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Currency'), findsOneWidget);
      expect(find.byType(ExchangeRateStatusWidget), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Dark Theme'), 200);
      expect(find.text('Dark Theme'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Allow notification'), 200);
      expect(find.text('Allow notification'), findsOneWidget);

      await tester.scrollUntilVisible(
          find.text('Auto budget reallocation'), 200);
      expect(find.text('Auto budget reallocation'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Financial Profile'), 200);
      expect(find.text('Financial Profile'), findsOneWidget);

      // Legacy tiles must be removed
      expect(find.textContaining('Sync'), findsNothing);
      expect(find.textContaining('Export'), findsNothing);
      expect(find.textContaining('Biometric'), findsNothing);
    });

    testWidgets(
        'currency dropdown converts budget & persists, and reverts on conversion failure',
        (tester) async {
      configureViewport(tester);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Open currency bottom sheet via DropdownSettingTile
      await tester.tap(find.text('Currency'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('USD').last);
      await tester.pumpAndSettle();

      expect(budgetViewModel.currencyChanges, ['USD']);
      expect(settingsService.currency, 'USD');

      // Failure path: revert to USD when switching to SGD fails
      budgetViewModel.shouldThrowOnCurrencyChange = true;
      await tester.tap(find.text('Currency'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('SGD').last);
      await tester.pumpAndSettle();

      expect(settingsService.currency, 'USD');
      expect(find.textContaining('Failed to update currency'), findsOneWidget);
    });

    testWidgets('denied notification permission keeps switch off and shows warning',
        (tester) async {
      configureViewport(tester);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Allow notification'), 200);
      await tester.pumpAndSettle();

      final notificationSwitch = find.descendant(
        of: find.ancestor(
          of: find.text('Allow notification'),
          matching: find.byType(SwitchSettingTile),
        ),
        matching: find.byType(Switch),
      );
      expect(notificationSwitch, findsOneWidget);

      await tester.tap(notificationSwitch);
      await tester.pumpAndSettle();

      expect(settingsService.allowNotification, isFalse);
      expect(find.textContaining('permission was denied'), findsOneWidget);
    });
  });
}
