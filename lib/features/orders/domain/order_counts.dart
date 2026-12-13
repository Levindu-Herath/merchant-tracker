import 'package:equatable/equatable.dart';

import 'order_status.dart';

/// How many orders are in each status, counted from the live status map.
class OrderCounts extends Equatable {
  /// Creates counts from per-status numbers.
  const OrderCounts(this._byStatus);

  /// Counts the values of a live `orderId -> status` map.
  factory OrderCounts.fromStatuses(Map<String, OrderStatus> statuses) {
    final byStatus = <OrderStatus, int>{};
    for (final status in statuses.values) {
      byStatus[status] = (byStatus[status] ?? 0) + 1;
    }
    return OrderCounts(Map.unmodifiable(byStatus));
  }

  final Map<OrderStatus, int> _byStatus;

  /// Every order, whatever its status.
  int get total => _byStatus.values.fold(0, (sum, n) => sum + n);

  /// Orders in [status]; 0 when there are none.
  int of(OrderStatus status) => _byStatus[status] ?? 0;

  /// Whether the merchant has no orders at all.
  bool get isEmpty => total == 0;

  @override
  List<Object?> get props => [_byStatus];
}
