import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/orders/data/order_live_data_source.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreOrderLiveDataSource source;

  setUp(() {
    db = FakeFirebaseFirestore();
    source = FirestoreOrderLiveDataSource(db);
  });

  Future<void> order(String id, String merchantId, String status) =>
      db.doc('orders/$id').set({'merchantId': merchantId, 'status': status});

  Timestamp at(int minute) =>
      Timestamp.fromDate(DateTime.utc(2026, 12, 13, 10, minute));

  group('watchStatuses', () {
    test('only this merchant\'s orders, keyed by ID', () async {
      await order('CF0001', 'MC-0002', 'draft');
      await order('CF0002', 'MC-0002', 'in_transit');
      await order('CF0003', 'MC-0009', 'delivered');

      expect(await source.watchStatuses('MC-0002').first, {
        'CF0001': OrderStatus.draft,
        'CF0002': OrderStatus.inTransit,
      });
    });

    test('emits again when a status changes', () async {
      await order('CF0001', 'MC-0002', 'out_for_delivery');
      final stream = source.watchStatuses('MC-0002');

      final expectation = expectLater(
        stream,
        emitsInOrder([
          {'CF0001': OrderStatus.outForDelivery},
          {'CF0001': OrderStatus.delivered},
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await db.doc('orders/CF0001').update({'status': 'delivered'});
      await expectation;
    });

    test('an unknown or missing status becomes unknown', () async {
      await order('CF0001', 'MC-0002', 'teleported');
      await db.doc('orders/CF0002').set({'merchantId': 'MC-0002'});

      expect(await source.watchStatuses('MC-0002').first, {
        'CF0001': OrderStatus.unknown,
        'CF0002': OrderStatus.unknown,
      });
    });
  });

  group('watchEvents', () {
    Future<void> event(String orderId, Map<String, Object?> data) =>
        db.collection('orders/$orderId/events').add(data);

    test('newest first, mapped from toStatus', () async {
      await event('CF0001', {
        'fromStatus': 'draft',
        'toStatus': 'confirmed',
        'note': 'Confirmed by merchant',
        'actorName': 'Iphone Store',
        'actorRole': 'Merchant',
        'createdAt': at(1),
      });
      await event('CF0001', {
        'fromStatus': 'confirmed',
        'toStatus': 'pickup_rider_assigned',
        'actorName': 'Demo Admin',
        'actorRole': 'Super Admin',
        'createdAt': at(5),
      });

      final events = await source.watchEvents('CF0001').first;

      expect(events.map((e) => e.status), [
        OrderStatus.pickupRiderAssigned,
        OrderStatus.confirmed,
      ]);
      expect(events.first.note, '');
      expect(events.first.actorName, 'Demo Admin');
      expect(events.first.createdAt, DateTime.utc(2026, 12, 13, 10, 5));
      expect(events.first.createdAt.isUtc, isTrue);
      expect(events.last.note, 'Confirmed by merchant');
    });

    test('only events of that order', () async {
      await event('CF0001', {'toStatus': 'confirmed', 'createdAt': at(1)});
      await event('CF0002', {'toStatus': 'cancelled', 'createdAt': at(2)});

      final events = await source.watchEvents('CF0001').first;

      expect(events.single.status, OrderStatus.confirmed);
    });

    test('skips documents without a status or time; unknown codes kept', () {
      expect(
        FirestoreOrderLiveDataSource.eventFromFirestore({
          'toStatus': 'confirmed',
        }),
        isNull,
      );
      expect(
        FirestoreOrderLiveDataSource.eventFromFirestore({'createdAt': at(1)}),
        isNull,
      );
      expect(
        FirestoreOrderLiveDataSource.eventFromFirestore({
          'toStatus': 'beamed_up',
          'createdAt': at(1),
        })?.status,
        OrderStatus.unknown,
      );
    });
  });
}
