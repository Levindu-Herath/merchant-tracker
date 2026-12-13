import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/orders/domain/order_counts.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

void main() {
  test('counts each status and the total', () {
    final counts = OrderCounts.fromStatuses(const {
      'CF1': OrderStatus.delivered,
      'CF2': OrderStatus.delivered,
      'CF3': OrderStatus.unknown,
    });

    expect(counts.total, 3);
    expect(counts.of(OrderStatus.delivered), 2);
    expect(counts.of(OrderStatus.unknown), 1);
    expect(counts.of(OrderStatus.draft), 0);
    expect(counts.isEmpty, isFalse);
  });

  test('no orders is empty', () {
    final counts = OrderCounts.fromStatuses(const {});

    expect(counts.total, 0);
    expect(counts.isEmpty, isTrue);
  });

  test('equal maps give equal counts', () {
    expect(
      OrderCounts.fromStatuses(const {'A': OrderStatus.draft}),
      OrderCounts.fromStatuses(const {'B': OrderStatus.draft}),
    );
  });
}
