// The registrar uses FCM registration tokens on purpose (see its class
// comment), so its tests stub the deprecated token API.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/notifications/data/push_token_registrar.dart';
import 'package:merchant_tracker/features/notifications/domain/push_registry.dart';
import 'package:mocktail/mocktail.dart';

class _MockMessaging extends Mock implements FirebaseMessaging {}

class _MockSettings extends Mock implements NotificationSettings {}

const _uid = 'uid-1';

void main() {
  late FakeFirebaseFirestore db;
  late _MockMessaging messaging;
  late StreamController<String> refreshes;
  late PushTokenRegistrar registrar;

  setUp(() {
    db = FakeFirebaseFirestore();
    messaging = _MockMessaging();
    refreshes = StreamController.broadcast();
    when(() => messaging.getToken()).thenAnswer((_) async => 'token-1');
    when(() => messaging.onTokenRefresh).thenAnswer((_) => refreshes.stream);
    when(() => messaging.deleteToken()).thenAnswer((_) async {});
    registrar = PushTokenRegistrar(messaging, db, platform: 'android');
  });

  tearDown(() => refreshes.close());

  CollectionReference<Map<String, dynamic>> tokens() =>
      db.collection('users').doc(_uid).collection('fcmTokens');

  Future<List<String>> tokenIds() async =>
      (await tokens().get()).docs.map((d) => d.id).toList()..sort();

  group('register', () {
    test('creates the token document when it is missing', () async {
      expect(await registrar.register(_uid), PushAvailability.available);

      final doc = await tokens().doc('token-1').get();
      expect(doc.exists, isTrue);
      expect(doc.data()!.keys.toSet(), {'platform', 'createdAt'});
      expect(doc.data()!['platform'], 'android');
      expect(doc.data()!['createdAt'], isA<Timestamp>());
    });

    test('skips the write when the document is already there', () async {
      final createdAt = Timestamp.fromDate(DateTime.utc(2026, 12, 1));
      await tokens().doc('token-1').set({
        'platform': 'android',
        'createdAt': createdAt,
      });

      expect(await registrar.register(_uid), PushAvailability.available);

      // An update would break the rules; the original is left as it was.
      final doc = await tokens().doc('token-1').get();
      expect(doc.data()!['createdAt'], createdAt);
      expect(await tokenIds(), ['token-1']);
    });

    test(
      'a null token means push is unavailable, and nothing is written',
      () async {
        when(() => messaging.getToken()).thenAnswer((_) async => null);

        expect(await registrar.register(_uid), PushAvailability.unavailable);
        expect(await tokenIds(), isEmpty);
      },
    );

    test('getToken throwing (iOS without APNs) is also unavailable', () async {
      when(() => messaging.getToken()).thenThrow(
        FirebaseException(plugin: 'messaging', code: 'apns-token-not-set'),
      );

      expect(await registrar.register(_uid), PushAvailability.unavailable);
      expect(await tokenIds(), isEmpty);
    });

    test('a refreshed token is created and the old one deleted', () async {
      await registrar.register(_uid);
      expect(await tokenIds(), ['token-1']);

      refreshes.add('token-2');
      await pumpEventQueue();

      expect(await tokenIds(), ['token-2']);
      expect(registrar.currentToken, 'token-2');
      final doc = await tokens().doc('token-2').get();
      expect(doc.data()!.keys.toSet(), {'platform', 'createdAt'});
    });

    test('a refresh to the same token changes nothing', () async {
      await registrar.register(_uid);
      refreshes.add('token-1');
      await pumpEventQueue();
      expect(await tokenIds(), ['token-1']);
    });

    test('registering again listens to refreshes once', () async {
      await registrar.register(_uid);
      await registrar.register(_uid);
      verify(() => messaging.onTokenRefresh).called(1);
    });
  });

  group('unregister', () {
    test('deletes the token document, then the token', () async {
      await registrar.register(_uid);

      final result = await registrar.unregister(_uid);

      expect(result, isA<Ok<void>>());
      expect(await tokenIds(), isEmpty);
      verify(() => messaging.deleteToken()).called(1);
      // Refreshes after logout no longer write anything.
      refreshes.add('token-3');
      await pumpEventQueue();
      expect(await tokenIds(), isEmpty);
    });

    test('reports a failure but still deletes the token', () async {
      await registrar.register(_uid);
      when(
        () => messaging.deleteToken(),
      ).thenThrow(FirebaseException(plugin: 'messaging', code: 'unavailable'));

      final result = await registrar.unregister(_uid);

      expect(result, isA<Err<void>>());
      expect(await tokenIds(), isEmpty);
    });
  });

  group('permission', () {
    NotificationSettings settings(AuthorizationStatus status) {
      final s = _MockSettings();
      when(() => s.authorizationStatus).thenReturn(status);
      return s;
    }

    test('maps every status', () {
      expect(
        PushTokenRegistrar.permissionOf(AuthorizationStatus.authorized),
        PushPermission.granted,
      );
      expect(
        PushTokenRegistrar.permissionOf(AuthorizationStatus.provisional),
        PushPermission.granted,
      );
      expect(
        PushTokenRegistrar.permissionOf(AuthorizationStatus.denied),
        PushPermission.denied,
      );
      expect(
        PushTokenRegistrar.permissionOf(AuthorizationStatus.deniedPermanently),
        PushPermission.denied,
      );
      expect(
        PushTokenRegistrar.permissionOf(AuthorizationStatus.notDetermined),
        PushPermission.notDetermined,
      );
    });

    test('requestPermission returns the answer', () async {
      when(() => messaging.requestPermission())
          .thenAnswer((_) async => settings(AuthorizationStatus.denied));
      expect(await registrar.requestPermission(), PushPermission.denied);
    });

    test('permission reads without asking', () async {
      when(() => messaging.getNotificationSettings())
          .thenAnswer((_) async => settings(AuthorizationStatus.authorized));
      expect(await registrar.permission(), PushPermission.granted);
      verifyNever(() => messaging.requestPermission());
    });
  });

  test('stores android and ios as the platform', () {
    expect(PushTokenRegistrar.platformName(TargetPlatform.android), 'android');
    expect(PushTokenRegistrar.platformName(TargetPlatform.iOS), 'ios');
  });
}
