import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/order_event.dart';
import '../domain/order_status.dart';

/// Live order data from Firestore.
///
/// Streams forward Firestore errors (such as `permission-denied`) as
/// errors; the repository turns them into failures.
abstract interface class OrderLiveDataSource {
  /// Status of every order of [merchantId], keyed by order ID.
  Stream<Map<String, OrderStatus>> watchStatuses(String merchantId);

  /// Status-change events of order [orderId], newest first.
  Stream<List<OrderEvent>> watchEvents(String orderId);
}

/// [OrderLiveDataSource] over [FirebaseFirestore].
class FirestoreOrderLiveDataSource implements OrderLiveDataSource {
  /// Creates the data source.
  FirestoreOrderLiveDataSource(this._db);

  final FirebaseFirestore _db;

  /// Top-level orders collection.
  static const ordersCollection = 'orders';

  /// Subcollection the status function writes events to.
  static const eventsCollection = 'events';

  @override
  Stream<Map<String, OrderStatus>> watchStatuses(String merchantId) {
    // The rules only allow reading orders whose merchantId matches the
    // token's claim, so the query must carry this filter or it is refused.
    return _db
        .collection(ordersCollection)
        .where('merchantId', isEqualTo: merchantId)
        .snapshots()
        // Offline with nothing cached, Firestore reports an empty result
        // from the cache. That is "unknown", not "no orders", so wait for
        // real data instead; the cubit times out if none arrives.
        .where((snapshot) => !_emptyFromCache(snapshot))
        .map(
          (snapshot) => {
            for (final doc in snapshot.docs)
              doc.id: OrderStatus.fromCode(_string(doc.data()['status'])),
          },
        );
  }

  @override
  Stream<List<OrderEvent>> watchEvents(String orderId) {
    return _db
        .collection(ordersCollection)
        .doc(orderId)
        .collection(eventsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs) ?eventFromFirestore(doc.data()),
          ],
        );
  }

  /// Maps an `events` document. Returns null for a document without a
  /// usable status or time, so one bad write cannot break the history.
  /// Events are written by the status function on the server, so a
  /// listener never sees a pending server timestamp.
  static OrderEvent? eventFromFirestore(Map<String, dynamic> data) {
    final status = _string(data['toStatus']);
    final createdAt = data['createdAt'];
    if (status == null || createdAt is! Timestamp) return null;
    return OrderEvent(
      status: OrderStatus.fromCode(status),
      note: _string(data['note']) ?? '',
      actorName: _string(data['actorName']) ?? '',
      actorRole: _string(data['actorRole']) ?? '',
      createdAt: createdAt.toDate().toUtc(),
    );
  }

  static bool _emptyFromCache(QuerySnapshot<Object?> snapshot) =>
      snapshot.docs.isEmpty && snapshot.metadata.isFromCache;

  static String? _string(Object? value) => value is String ? value : null;
}
