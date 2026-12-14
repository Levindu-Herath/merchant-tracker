import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../core/error/firebase_failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/push_registry.dart';

/// [PushRegistry] over [FirebaseMessaging] and Firestore.
///
/// Uses FCM registration tokens (`getToken`, `onTokenRefresh`,
/// `deleteToken`), which firebase_messaging 17 marks deprecated in favour of
/// Firebase Installation ID registration. The status function sends to
/// registration tokens with `sendEachForMulticast`, so moving to FIDs is a
/// change to both sides, not this class alone.
///
/// The token is the document ID under `users/{uid}/fcmTokens`. The rules
/// allow create and delete there but not update, so a document is read
/// before it is written, and a refreshed token is a new document plus a
/// delete of the old one.
class PushTokenRegistrar implements PushRegistry {
  /// Creates the registrar. [platform] is stored on the token document
  /// (`android` or `ios`). Network calls that hang longer than [timeout]
  /// are given up on, so logout never waits on a dead connection.
  PushTokenRegistrar(
    this._messaging,
    this._db, {
    String? platform,
    this.timeout = const Duration(seconds: 10),
  }) : platform = platform ?? platformName(defaultTargetPlatform);

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;

  /// Stored as `platform` on each token document.
  final String platform;

  /// Longest wait for FCM or Firestore.
  final Duration timeout;

  String? _uid;
  String? _token;
  StreamSubscription<String>? _refreshes;

  /// The token this device registered last, if any.
  @visibleForTesting
  String? get currentToken => _token;

  /// `android`, `ios`, or the platform's own name elsewhere.
  static String platformName(TargetPlatform target) => switch (target) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => target.name.toLowerCase(),
  };

  /// The token document for [token] under [uid].
  DocumentReference<Map<String, dynamic>> tokenDoc(String uid, String token) =>
      _db.collection('users').doc(uid).collection('fcmTokens').doc(token);

  @override
  Future<PushPermission> permission() async {
    try {
      final settings = await _messaging.getNotificationSettings();
      return permissionOf(settings.authorizationStatus);
    } catch (error, stack) {
      _log('permission', error, stack);
      return PushPermission.notDetermined;
    }
  }

  @override
  Future<PushPermission> requestPermission() async {
    try {
      final settings = await _messaging.requestPermission();
      return permissionOf(settings.authorizationStatus);
    } catch (error, stack) {
      _log('requestPermission', error, stack);
      return PushPermission.notDetermined;
    }
  }

  /// Maps FCM's status to [PushPermission]. iOS provisional counts as
  /// granted: notifications are delivered, quietly.
  static PushPermission permissionOf(AuthorizationStatus status) =>
      switch (status) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PushPermission.granted,
        AuthorizationStatus.denied ||
        AuthorizationStatus.deniedPermanently => PushPermission.denied,
        AuthorizationStatus.notDetermined => PushPermission.notDetermined,
      };

  @override
  Future<PushAvailability> register(String uid) async {
    if (_uid != uid) {
      await _refreshes?.cancel();
      _refreshes = null;
      _token = null;
    }
    _uid = uid;
    // Listen before asking, so a refresh during getToken is not missed.
    // ignore: deprecated_member_use, see the class comment.
    _refreshes ??= _messaging.onTokenRefresh.listen(
      _onRefresh,
      onError: (Object error, StackTrace stack) =>
          _log('onTokenRefresh', error, stack),
    );

    final token = await _fetchToken();
    if (token == null) return PushAvailability.unavailable;
    _token = token;
    await _saveIfMissing(uid, token);
    return PushAvailability.available;
  }

  @override
  Future<Result<void>> unregister(String uid) async {
    await _refreshes?.cancel();
    _refreshes = null;
    _uid = null;
    final token = _token;
    _token = null;

    Object? firstError;
    if (token != null) {
      try {
        await tokenDoc(uid, token).delete().timeout(timeout);
      } catch (error, stack) {
        _log('unregister: delete token document', error, stack);
        firstError ??= error;
      }
    }
    try {
      // ignore: deprecated_member_use, see the class comment.
      await _messaging.deleteToken().timeout(timeout);
    } catch (error, stack) {
      _log('unregister: deleteToken', error, stack);
      firstError ??= error;
    }
    return firstError == null
        ? const Ok(null)
        : Err(firestoreFailure(firstError));
  }

  /// The FCM token, or null when push is unavailable. On iOS without an
  /// APNs key, getToken throws (`apns-token-not-set`) or returns null.
  Future<String?> _fetchToken() async {
    try {
      // ignore: deprecated_member_use, see the class comment.
      final token = await _messaging.getToken().timeout(timeout);
      if (token == null || token.isEmpty) {
        AppLogger.debug('Push unavailable: no FCM token', name: 'push');
        return null;
      }
      return token;
    } catch (error) {
      // Expected without an APNs key; not an error worth a stack trace.
      AppLogger.debug('Push unavailable: ${error.runtimeType}', name: 'push');
      return null;
    }
  }

  /// Creates the token document unless it exists. Failures are logged:
  /// a missing token only costs pushes, never the app.
  Future<void> _saveIfMissing(String uid, String token) async {
    try {
      final ref = tokenDoc(uid, token);
      final existing = await ref.get().timeout(timeout);
      if (existing.exists) return;
      await ref.set(newTokenData(platform)).timeout(timeout);
    } catch (error, stack) {
      _log('save token', error, stack);
    }
  }

  Future<void> _onRefresh(String token) async {
    final uid = _uid;
    final old = _token;
    if (uid == null || token.isEmpty || token == old) return;
    _token = token;
    await _saveIfMissing(uid, token);
    if (old == null) return;
    try {
      await tokenDoc(uid, old).delete().timeout(timeout);
    } catch (error, stack) {
      _log('delete old token', error, stack);
    }
  }

  /// The new token document: exactly `platform` and `createdAt`.
  static Map<String, Object> newTokenData(String platform) => {
    'platform': platform,
    'createdAt': FieldValue.serverTimestamp(),
  };

  void _log(String step, Object error, StackTrace stack) => AppLogger.error(
    'PushTokenRegistrar $step failed',
    error: error,
    stackTrace: stack,
    name: 'push',
  );
}
