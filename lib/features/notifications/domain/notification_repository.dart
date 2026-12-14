import '../../../core/error/result.dart';
import 'app_notification.dart';

/// The inbox at `users/{uid}/notifications`.
abstract interface class NotificationRepository {
  /// The newest [inboxLimit] notifications of [uid], newest first. Errors
  /// arrive as [Err] items.
  Stream<Result<List<AppNotification>>> watchInbox(String uid);

  /// How many of [uid]'s notifications are unread, live. Errors are
  /// swallowed: a badge that stops updating is better than a broken bar.
  Stream<int> watchUnreadCount(String uid);

  /// Marks notification [id] read. Changes only the `read` field.
  Future<Result<void>> markRead(String uid, String id);

  /// Marks every unread notification of [uid] read.
  Future<Result<void>> markAllRead(String uid);
}

/// How many notifications the inbox shows.
const inboxLimit = 50;
