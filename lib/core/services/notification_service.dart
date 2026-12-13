import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Sets up local notifications on Android and iOS.
///
/// Only initialisation lives here for now. Asking for permission, FCM tokens
/// and showing foreground pushes are added in the notifications feature.
class NotificationService {
  /// Creates the service around a plugin instance.
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  /// Android channel used for order status pushes. Must match the channel
  /// the status function sends to.
  static const orderUpdatesChannel = AndroidNotificationChannel(
    'order_updates',
    'Order updates',
    description: 'Status changes on your orders',
    importance: Importance.high,
  );

  /// Initialises the plugin for both platforms and creates the Android
  /// channel. Does not prompt: permission is asked after login, with context.
  Future<void> init() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(orderUpdatesChannel);
  }
}
