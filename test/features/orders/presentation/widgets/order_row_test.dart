import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/presentation/widgets/order_row.dart';

void main() {
  test('Track order only once the order has left the merchant', () {
    const notYet = {
      OrderStatus.draft,
      OrderStatus.confirmed,
      OrderStatus.pickupRiderAssigned,
      OrderStatus.cancelled,
      OrderStatus.unknown,
    };
    for (final status in OrderStatus.values) {
      expect(
        OrderRowAction.forStatus(status).contains(OrderRowAction.track),
        !notYet.contains(status),
        reason: status.name,
      );
      expect(OrderRowAction.forStatus(status).take(2), [
        OrderRowAction.viewDetails,
        OrderRowAction.activity,
      ]);
    }
  });
}
