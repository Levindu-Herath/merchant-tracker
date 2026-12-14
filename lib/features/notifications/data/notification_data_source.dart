import 'package:cloud_firestore/cloud_firestore.dart';

import '../../orders/domain/order_status.dart';
import '../domain/app_notification.dart';
import '../domain/notification_repository.dart';

/// The inbox in Firestore, under `users/{uid}/notifications`.
///
/// Errors are thrown or streamed as they come; the repository maps them.
abstract interface class NotificationDataSource {
  /// The newest [inboxLimit] notifications, newest first.
  Stream<List<AppNotification>> watchInbox(String uid);

  /// The number of unread notifications.
  Stream<int> watchUnreadCount(String uid);

  /// Sets `read: true` on one notification.
  Future<void> markRead(String uid, String id);

  /// Sets `read: true` on every unread notification.
  Future<void> markAllRead(String uid);
}

/// [NotificationDataSource] over [FirebaseFirestore].
class FirestoreNotificationDataSource implements NotificationDataSource {
  /// Creates the data source.
  FirestoreNotificationDataSource(this._db);

  final FirebaseFirestore _db;

  /// Firestore takes at most 500 writes in one batch.
  static const _batchLimit = 500;

  /// The badge stops counting here and shows "99+".
  static const unreadCountCap = 100;

  CollectionReference<Map<String, dynamic>> _inbox(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  @override
  Stream<List<AppNotification>> watchInbox(String uid) =>
      _inbox(uid)
          .orderBy('createdAt', descending: true)
          .limit(inboxLimit)
          .snapshots()
          .map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                ?notificationFromFirestore(doc.id, doc.data()),
            ],
          );

  @override
  Stream<int> watchUnreadCount(String uid) =>
      _inbox(uid)
          .where('read', isEqualTo: false)
          .limit(unreadCountCap)
          .snapshots()
          .map((snapshot) => snapshot.size);

  @override
  Future<void> markRead(String uid, String id) =>
      _inbox(uid).doc(id).update(readUpdate);

  @override
  Future<void> markAllRead(String uid) async {
    // Loops so more than one batch of unread notifications is cleared too.
    while (true) {
      final unread = await _inbox(uid)
          .where('read', isEqualTo: false)
          .limit(_batchLimit)
          .get();
      if (unread.docs.isEmpty) return;
      final batch = _db.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, readUpdate);
      }
      await batch.commit();
      if (unread.docs.length < _batchLimit) return;
    }
  }

  /// The only change the rules allow on a notification.
  static const readUpdate = <String, Object>{'read': true};

  /// Maps a notification document. Returns null for one without an order
  /// ID or a time, so one bad write cannot break the inbox.
  static AppNotification? notificationFromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final orderId = data['orderId'];
    final createdAt = data['createdAt'];
    if (orderId is! String || createdAt is! Timestamp) return null;
    final status = OrderStatus.fromCode(_string(data['toStatus']));
    return AppNotification(
      id: id,
      orderId: orderId,
      title: _string(data['title']) ?? 'Order $orderId updated',
      body: _string(data['body']) ?? status.label,
      toStatus: status,
      read: data['read'] == true,
      createdAt: createdAt.toDate().toUtc(),
    );
  }

  static String? _string(Object? value) => value is String ? value : null;
}
