import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/orders/domain/order_event.dart';
import 'package:merchant_tracker/features/orders/domain/order_history.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

OrderEvent event(
  OrderStatus status,
  DateTime at, {
  String note = '',
  String actor = 'Demo Admin',
}) => OrderEvent(
  status: status,
  note: note,
  actorName: actor,
  actorRole: 'Super Admin',
  createdAt: at,
);

void main() {
  final t1 = DateTime.utc(2026, 12, 7, 9);
  final t2 = DateTime.utc(2026, 12, 7, 12);
  final t3 = DateTime.utc(2026, 12, 7, 15);

  test('newest first across both sources', () {
    final rest = [
      event(OrderStatus.inTransit, t2),
      event(OrderStatus.confirmed, t1),
    ];
    final live = [event(OrderStatus.delivered, t3)];

    expect(mergeHistory(rest, live).map((e) => e.status), [
      OrderStatus.delivered,
      OrderStatus.inTransit,
      OrderStatus.confirmed,
    ]);
  });

  test('the same change in both is kept once, as the live copy', () {
    final rest = [event(OrderStatus.delivered, t3, note: 'from REST')];
    // Firestore stores milliseconds the API rounded away.
    final live = [
      event(
        OrderStatus.delivered,
        t3.add(const Duration(milliseconds: 420)),
        note: 'from Firestore',
      ),
    ];

    final merged = mergeHistory(rest, live);
    expect(merged, hasLength(1));
    expect(merged.single.note, 'from Firestore');
  });

  test('a different status at the same time is not a duplicate', () {
    final merged = mergeHistory(
      [event(OrderStatus.inTransit, t2)],
      [event(OrderStatus.outForDelivery, t2)],
    );
    expect(merged, hasLength(2));
  });

  test('equal times keep live before REST', () {
    final merged = mergeHistory(
      [event(OrderStatus.inTransit, t2, actor: 'rest')],
      [event(OrderStatus.outForDelivery, t2, actor: 'live')],
    );
    expect(merged.map((e) => e.actorName), ['live', 'rest']);
  });

  test('both empty is empty', () {
    expect(mergeHistory(const [], const []), isEmpty);
  });
}
