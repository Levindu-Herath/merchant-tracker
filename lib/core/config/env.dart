/// Build-time configuration, read from `--dart-define-from-file=env/dev.json`.
///
/// Values are compile-time constants, so nothing secret should go in the env
/// file: anything here ends up inside the app binary.
abstract final class Env {
  /// `dev`, `staging` or `prod`.
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  /// Base URL of the Postman mock server that serves the read API.
  static const String mockBaseUrl = String.fromEnvironment('MOCK_BASE_URL');

  /// URL of the Vercel `update-order-status` function. Optional in the app.
  static const String statusApiUrl = String.fromEnvironment('STATUS_API_URL');

  /// Whether the mock base URL was supplied at build time.
  static bool get hasMockBaseUrl => mockBaseUrl.isNotEmpty;
}
