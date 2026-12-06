import 'package:flutter_test/flutter_test.dart';

import 'package:budgie/data/infrastructure/services/settings_service.dart';
import '../helpers/test_fakes.dart';

void main() {
  group('SettingsService', () {
    test('loads defaults and persists updates across instances', () async {
      final storage = FakeSettingsStorage();
      final permission = FakePermissionHandlerService();
      final listener = FakeNotificationListenerService();

      final service = SettingsService(
        storage: storage,
        permissionHandler: permission,
        notificationListenerService: listener,
        initializeExpenseExtraction: () async {},
      );

      expect(service.theme, 'light');
      expect(service.currency, 'MYR');
      expect(service.allowNotification, isFalse);
      expect(service.autoBudget, isFalse);

      await service.updateTheme('dark');
      await service.updateCurrency('SGD');
      await service.updateAutoBudgetSetting(true);

      final reloaded = SettingsService(
        storage: storage,
        permissionHandler: permission,
        notificationListenerService: listener,
        initializeExpenseExtraction: () async {},
      );
      await reloaded.loadPersistedSettings();

      expect(reloaded.theme, 'dark');
      expect(reloaded.currency, 'SGD');
      expect(reloaded.autoBudget, isTrue);
    });

    test('updateCurrency reverts on storage failure and rethrows', () async {
      final storage = FakeSettingsStorage(initialCurrency: 'MYR');
      final service = SettingsService(
        storage: storage,
        permissionHandler: FakePermissionHandlerService(),
        notificationListenerService: FakeNotificationListenerService(),
        initializeExpenseExtraction: () async {},
      );
      await service.loadPersistedSettings();

      storage.throwOnSave = true;
      await expectLater(service.updateCurrency('USD'), throwsException);
      expect(service.currency, 'MYR');
    });

    test('notification detection toggle respects permission check and starts/stops listener',
        () async {
      final storage = FakeSettingsStorage();
      final permission = FakePermissionHandlerService(
        basicNotificationGranted: false,
        listenerPermissionGranted: false,
      );
      final listener = FakeNotificationListenerService();

      final service = SettingsService(
        storage: storage,
        permissionHandler: permission,
        notificationListenerService: listener,
        initializeExpenseExtraction: () async {},
      );
      await service.loadPersistedSettings();

      // Blocked when permissions missing
      expect(await service.updateNotificationSetting(true), isFalse);
      expect(service.allowNotification, isFalse);
      expect(listener.started, isFalse);

      // Allowed when permissions granted
      permission.basicNotificationGranted = true;
      permission.listenerPermissionGranted = true;
      expect(await service.updateNotificationSetting(true), isTrue);
      expect(service.allowNotification, isTrue);
      expect(listener.started, isTrue);

      // Disabling stops listener
      expect(await service.updateNotificationSetting(false), isTrue);
      expect(service.allowNotification, isFalse);
      expect(listener.stopped, isTrue);
    });

    test('resetToDefaults restores initial settings', () async {
      final storage = FakeSettingsStorage(
        initialTheme: 'dark',
        initialCurrency: 'EUR',
        initialAllowNotification: true,
        initialAutoBudget: true,
      );
      final service = SettingsService(
        storage: storage,
        permissionHandler: FakePermissionHandlerService(),
        notificationListenerService: FakeNotificationListenerService(),
        initializeExpenseExtraction: () async {},
      );
      await service.loadPersistedSettings();
      expect(service.theme, 'dark');

      await service.resetToDefaults();
      expect(service.theme, 'light');
      expect(service.currency, 'MYR');
      expect(service.allowNotification, isFalse);
      expect(service.autoBudget, isFalse);
    });
  });
}
