import 'package:equatable/equatable.dart';

import '../../orders/domain/order_status.dart';

/// One row of Status Statistics: how many orders are in [status].
class StatusSummary extends Equatable {
  /// Creates a row.
  const StatusSummary({
    required this.status,
    required this.count,
    required this.deliveryChargeCents,
    required this.ratio,
  });

  /// The order status this row counts.
  final OrderStatus status;

  /// Orders currently in [status].
  final int count;

  /// Delivery charges of those orders, in cents.
  final int deliveryChargeCents;

  /// Share of all orders, from 0 to 1.
  final double ratio;

  @override
  List<Object?> get props => [status, count, deliveryChargeCents, ratio];
}
