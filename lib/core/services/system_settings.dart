import 'package:app_settings/app_settings.dart';

/// Opens the phone's settings for this app.
abstract interface class SystemSettings {
  /// Opens this app's notification settings (Android and iOS).
  Future<void> openNotificationSettings();
}

/// [SystemSettings] through the app_settings plugin.
class DeviceSystemSettings implements SystemSettings {
  /// Creates the settings opener.
  const DeviceSystemSettings();

  @override
  Future<void> openNotificationSettings() =>
      AppSettings.openAppSettings(type: AppSettingsType.notification);
}
