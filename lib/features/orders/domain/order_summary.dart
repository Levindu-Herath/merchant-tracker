import 'package:equatable/equatable.dart';

import 'order_status.dart';

/// One row of the orders list.
class OrderSummary extends Equatable {
  /// Creates a row.
  const OrderSummary({
    required this.id,
    required this.status,
    required this.customerName,
    required this.destinationCity,
    required this.codCents,
    required this.createdAt,
  });

  /// Order ID, such as `CF0003034`.
  final String id;

  /// Current status.
  final OrderStatus status;

  /// Who receives the parcel.
  final String customerName;

  /// Where it is going.
  final String destinationCity;

  /// Cash to collect on delivery, in cents.
  final int codCents;

  /// When the order was created, in UTC.
  final DateTime createdAt;

  /// A copy with [status] replaced, for live status updates.
  OrderSummary withStatus(OrderStatus status) => OrderSummary(
    id: id,
    status: status,
    customerName: customerName,
    destinationCity: destinationCity,
    codCents: codCents,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    id,
    status,
    customerName,
    destinationCity,
    codCents,
    createdAt,
  ];
}
