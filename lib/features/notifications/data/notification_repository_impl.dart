import 'dart:async';

import '../../../core/error/firebase_failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/app_notification.dart';
import '../domain/notification_repository.dart';
import 'notification_data_source.dart';

/// [NotificationRepository] over Firestore. Never throws.
class NotificationRepositoryImpl implements NotificationRepository {
  /// Creates the repository. A write the server has not confirmed within
  /// [writeTimeout] is treated as done: Firestore sends it once online.
  NotificationRepositoryImpl(
    this._source, {
    this.writeTimeout = const Duration(seconds: 10),
  });

  final NotificationDataSource _source;

  /// How long to wait for the server before calling a write queued.
  final Duration writeTimeout;

  @override
  Stream<Result<List<AppNotification>>> watchInbox(String uid) => _source
      .watchInbox(uid)
      .transform(
        StreamTransformer.fromHandlers(
          handleData: (items, sink) => sink.add(Ok(items)),
          handleError: (error, stack, sink) {
            _log('watchInbox', error, stack);
            sink.add(Err(firestoreFailure(error)));
          },
        ),
      );

  @override
  Stream<int> watchUnreadCount(String uid) => _source
      .watchUnreadCount(uid)
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (error, stack, sink) =>
              _log('watchUnreadCount', error, stack),
        ),
      );

  @override
  Future<Result<void>> markRead(String uid, String id) =>
      _write('markRead', () => _source.markRead(uid, id));

  @override
  Future<Result<void>> markAllRead(String uid) =>
      _write('markAllRead', () => _source.markAllRead(uid));

  Future<Result<void>> _write(
    String name,
    Future<void> Function() write,
  ) async {
    try {
      await write().timeout(writeTimeout);
      return const Ok(null);
    } on TimeoutException {
      // Offline: the update is queued and the live list already shows it.
      return const Ok(null);
    } catch (error, stack) {
      _log(name, error, stack);
      return Err(firestoreFailure(error));
    }
  }

  void _log(String name, Object error, StackTrace stack) => AppLogger.error(
    'NotificationRepository.$name failed',
    error: error,
    stackTrace: stack,
  );
}
