import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/notifications/data/notification_data_source.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

const _uid = 'uid-1';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreNotificationDataSource source;

  setUp(() {
    db = FakeFirebaseFirestore();
    source = FirestoreNotificationDataSource(db);
  });

  CollectionReference<Map<String, dynamic>> inbox() =>
      db.collection('users').doc(_uid).collection('notifications');

  Future<void> seed(String id, {required bool read, required int minute}) =>
      inbox().doc(id).set({
        'orderId': 'CF0003034',
        'title': 'Order CF0003034 updated',
        'body': 'Out for Delivery',
        'toStatus': 'out_for_delivery',
        'read': read,
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 14, 4, minute)),
      });

  test('maps a document', () {
    final n = FirestoreNotificationDataSource.notificationFromFirestore('n1', {
      'orderId': 'CF0003034',
      'title': 'Order CF0003034 updated',
      'body': 'Out for Delivery',
      'toStatus': 'out_for_delivery',
      'read': false,
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 14, 4, 30)),
    })!;
    expect(n.toStatus, OrderStatus.outForDelivery);
    expect(n.read, isFalse);
    expect(n.createdAt, DateTime.utc(2026, 12, 14, 4, 30));
  });

  test('skips a document without an order or a time', () {
    expect(
      FirestoreNotificationDataSource.notificationFromFirestore('x', {
        'createdAt': Timestamp.now(),
      }),
      isNull,
    );
    expect(
      FirestoreNotificationDataSource.notificationFromFirestore('x', {
        'orderId': 'CF0003034',
      }),
      isNull,
    );
  });

  test('the inbox is newest first and the count is unread only', () async {
    await seed('old', read: true, minute: 1);
    await seed('new', read: false, minute: 2);
    await seed('mid', read: false, minute: 3);

    final items = await source.watchInbox(_uid).first;
    expect(items.map((n) => n.id), ['mid', 'new', 'old']);
    expect(await source.watchUnreadCount(_uid).first, 2);
  });

  test('mark read changes only the read field', () async {
    await seed('n1', read: false, minute: 1);
    final before = (await inbox().doc('n1').get()).data()!;

    await source.markRead(_uid, 'n1');

    final after = (await inbox().doc('n1').get()).data()!;
    expect(after, {...before, 'read': true});
    expect(FirestoreNotificationDataSource.readUpdate, {'read': true});
  });

  test('mark all read clears every unread one', () async {
    await seed('a', read: false, minute: 1);
    await seed('b', read: true, minute: 2);
    await seed('c', read: false, minute: 3);

    await source.markAllRead(_uid);

    expect(await source.watchUnreadCount(_uid).first, 0);
  });
}
