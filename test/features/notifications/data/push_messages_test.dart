import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/services/deep_links.dart';
import 'package:merchant_tracker/core/services/notification_service.dart';
import 'package:merchant_tracker/features/notifications/data/push_messages.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationService extends Mock implements NotificationService {}

RemoteMessage _push(Map<String, String> data, {String? title, String? body}) =>
    RemoteMessage(
      data: data,
      notification: title == null
          ? null
          : RemoteNotification(title: title, body: body),
    );

const _statusData = {
  'type': 'order_status',
  'orderId': 'CF0003034',
  'status': 'out_for_delivery',
};

void main() {
  late StreamController<RemoteMessage> foreground;
  late StreamController<RemoteMessage> opened;
  late StreamController<String> taps;
  late _MockNotificationService notifications;
  late DeepLinks links;
  RemoteMessage? initial;

  setUp(() {
    foreground = StreamController.broadcast();
    opened = StreamController.broadcast();
    taps = StreamController.broadcast();
    notifications = _MockNotificationService();
    links = DeepLinks();
    initial = null;
    when(() => notifications.taps).thenAnswer((_) => taps.stream);
    when(() => notifications.launchPayload()).thenAnswer((_) async => null);
    when(
      () => notifications.showOrderUpdate(
        orderId: any(named: 'orderId'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async {});
  });

  Future<PushMessages> start() async {
    final messages = PushMessages(
      onMessage: foreground.stream,
      onMessageOpenedApp: opened.stream,
      initialMessage: () async => initial,
      notifications: notifications,
      links: links,
    );
    await messages.start();
    addTearDown(messages.dispose);
    return messages;
  }

  test(
    'a foreground push shows a local notification with the order ID',
    () async {
      await start();
      foreground.add(
        _push(
          _statusData,
          title: 'Order CF0003034 updated',
          body: 'Out for Delivery',
        ),
      );
      await pumpEventQueue();

      verify(
        () => notifications.showOrderUpdate(
          orderId: 'CF0003034',
          title: 'Order CF0003034 updated',
          body: 'Out for Delivery',
        ),
      ).called(1);
      expect(links.pending, isNull);
    },
  );

  test('a foreground push of another kind is ignored', () async {
    await start();
    foreground.add(_push({'type': 'promo', 'orderId': 'CF0003034'}));
    await pumpEventQueue();
    verifyNever(
      () => notifications.showOrderUpdate(
        orderId: any(named: 'orderId'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    );
  });

  test('a tap from the background queues the order', () async {
    await start();
    opened.add(_push(_statusData));
    await pumpEventQueue();
    expect(links.pending, 'CF0003034');
  });

  test('the push that launched the app queues the order', () async {
    initial = _push(_statusData);
    await start();
    expect(links.pending, 'CF0003034');
  });

  test('a tap on the local notification queues the order', () async {
    await start();
    taps.add('CF0003068');
    await pumpEventQueue();
    expect(links.pending, 'CF0003068');
  });

  test('a bad order ID is never queued', () async {
    await start();
    opened.add(_push({..._statusData, 'orderId': '../settings'}));
    taps.add('not-an-order');
    await pumpEventQueue();
    expect(links.pending, isNull);
  });
}
