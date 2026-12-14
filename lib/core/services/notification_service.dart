import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../utils/logger.dart';

/// Local notifications on Android and iOS: shows order pushes that arrive
/// while the app is in the foreground, and reports taps on them.
class NotificationService {
  /// Creates the service around a plugin instance.
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();

  /// Android channel used for order status pushes. Must match the channel
  /// the status function sends to.
  static const orderUpdatesChannel = AndroidNotificationChannel(
    'order_updates',
    'Order updates',
    description: 'Status changes on your orders',
    importance: Importance.high,
  );

  /// The payload of each tapped local notification: an order ID.
  Stream<String> get taps => _taps.stream;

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
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) _taps.add(payload);
      },
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(orderUpdatesChannel);
  }

  /// The payload of the local notification that launched the app, if one
  /// did.
  Future<String?> launchPayload() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return details.notificationResponse?.payload;
    } catch (error, stack) {
      AppLogger.error(
        'Reading notification launch details failed',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }

  /// Shows an order update on the `order_updates` channel with [orderId]
  /// as the payload. A newer update to the same order replaces the older
  /// one instead of stacking.
  Future<void> showOrderUpdate({
    required String orderId,
    required String title,
    required String body,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        orderUpdatesChannel.id,
        orderUpdatesChannel.name,
        channelDescription: orderUpdatesChannel.description,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
    );
    await _plugin.show(
      id: notificationIdFor(orderId),
      title: title,
      body: body,
      notificationDetails: details,
      payload: orderId,
    );
  }

  /// A stable ID per order, so updates to one order replace each other:
  /// the digits of CF0003034, or a hash for anything else.
  static int notificationIdFor(String orderId) {
    final digits = RegExp(r'^CF(\d{7})$').firstMatch(orderId)?.group(1);
    return digits != null ? int.parse(digits) : orderId.hashCode & 0x7fffffff;
  }
}
