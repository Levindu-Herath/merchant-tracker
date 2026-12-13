import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

void main() {
  const apiCodes = [
    'draft',
    'confirmed',
    'pickup_rider_assigned',
    'picked_up',
    'received_origin_warehouse',
    'in_transit',
    'received_destination_warehouse',
    'out_for_delivery',
    'delivered',
    'partially_delivered',
    'failed_to_deliver',
    'rescheduled',
    'cancelled',
  ];

  test('every API code maps to its own status', () {
    final mapped = apiCodes.map(OrderStatus.fromCode).toList();

    expect(mapped, isNot(contains(OrderStatus.unknown)));
    expect(mapped.toSet(), hasLength(13));
    for (final code in apiCodes) {
      expect(OrderStatus.fromCode(code).code, code);
    }
  });

  test('unknown, empty and null codes become unknown', () {
    expect(OrderStatus.fromCode('teleported'), OrderStatus.unknown);
    expect(OrderStatus.fromCode(''), OrderStatus.unknown);
    expect(OrderStatus.fromCode(null), OrderStatus.unknown);
  });

  test('codes are matched without case or spaces', () {
    expect(OrderStatus.fromCode(' In_Transit '), OrderStatus.inTransit);
  });

  test('allowed transitions follow the table', () {
    expect(OrderStatus.draft.canMoveTo(OrderStatus.confirmed), isTrue);
    expect(OrderStatus.draft.canMoveTo(OrderStatus.delivered), isFalse);
    expect(OrderStatus.pickedUp.canMoveTo(OrderStatus.cancelled), isFalse);
    expect(OrderStatus.outForDelivery.next, {
      OrderStatus.delivered,
      OrderStatus.partiallyDelivered,
      OrderStatus.failedToDeliver,
      OrderStatus.rescheduled,
    });
    expect(
      OrderStatus.rescheduled.canMoveTo(OrderStatus.outForDelivery),
      isTrue,
    );
  });

  test('final statuses allow nothing', () {
    for (final status in OrderStatus.values) {
      expect(
        status.isFinal,
        status.next.isEmpty && status != OrderStatus.unknown,
        reason: status.name,
      );
    }
    expect(OrderStatus.unknown.next, isEmpty);
  });
}
