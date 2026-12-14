import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/services/deep_links.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/logger.dart';

/// Handles a push while the app is in the background or terminated.
///
/// The system already shows the notification from the payload's
/// `notification` block, and the inbox entry was written to Firestore
/// before the push was sent, so there is nothing to do here. It is
/// registered so FCM delivers data to the app at all. Top level and kept
/// by `vm:entry-point`, because it runs in its own isolate.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

/// Connects FCM to the app: shows foreground pushes as local notifications
/// and turns every kind of tap into a pending [DeepLinks] order.
class PushMessages {
  /// Creates the router. The streams are FCM's static streams in the app
  /// and plain controllers in tests.
  PushMessages({
    required this._onMessage,
    required this._onMessageOpenedApp,
    required this._initialMessage,
    required this._notifications,
    required this._links,
  });

  final Stream<RemoteMessage> _onMessage;
  final Stream<RemoteMessage> _onMessageOpenedApp;
  final Future<RemoteMessage?> Function() _initialMessage;
  final NotificationService _notifications;
  final DeepLinks _links;
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// The order a push is about, or null when it is not an order status
  /// push.
  static String? orderIdOf(RemoteMessage message) {
    final data = message.data;
    if (data['type'] != 'order_status') return null;
    final orderId = data['orderId'];
    return orderId is String && DeepLinks.orderIdPattern.hasMatch(orderId)
        ? orderId
        : null;
  }

  /// Starts listening, and opens the push or local notification that
  /// launched the app, if any. Call once, before `runApp`.
  Future<void> start() async {
    _subscriptions
      ..add(_onMessage.listen(_showInForeground))
      ..add(_onMessageOpenedApp.listen((m) => _links.openOrder(orderIdOf(m))))
      ..add(_notifications.taps.listen(_links.openOrder));

    try {
      final initial = await _initialMessage();
      if (initial != null) _links.openOrder(orderIdOf(initial));
    } catch (error, stack) {
      AppLogger.error(
        'Reading the launch push failed',
        error: error,
        stackTrace: stack,
      );
    }
    _links.openOrder(await _notifications.launchPayload());
  }

  Future<void> _showInForeground(RemoteMessage message) async {
    final orderId = orderIdOf(message);
    if (orderId == null) return;
    // The unread badge follows Firestore, which already has the entry.
    try {
      await _notifications.showOrderUpdate(
        orderId: orderId,
        title: message.notification?.title ?? 'Order $orderId updated',
        body: message.notification?.body ?? '',
      );
    } catch (error, stack) {
      AppLogger.error(
        'Showing a foreground push failed',
        error: error,
        stackTrace: stack,
      );
    }
  }

  /// Stops listening.
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }
}
