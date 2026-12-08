/// Build-time application configuration.
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'BUDGIE_API_BASE_URL',
    defaultValue: 'https://budgie-api.kailiang0120.workers.dev',
  );

  static const apiVersion = String.fromEnvironment(
    'BUDGIE_API_VERSION',
    defaultValue: 'v1',
  );

  static const enableVerboseLogging = bool.fromEnvironment(
    'BUDGIE_VERBOSE_LOGGING',
    defaultValue: false,
  );
}
