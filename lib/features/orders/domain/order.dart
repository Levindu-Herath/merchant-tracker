import 'package:equatable/equatable.dart';

import 'order_status.dart';
import 'order_summary.dart';

/// Full order details, as on View Order Details.
class Order extends Equatable {
  /// Creates an order.
  const Order({
    required this.id,
    required this.status,
    required this.codCents,
    required this.deliveryChargeCents,
    required this.weightKg,
    required this.createdAt,
    required this.merchant,
    required this.customer,
  });

  /// Order ID, such as `CF0003034`.
  final String id;

  /// Current status.
  final OrderStatus status;

  /// Cash to collect on delivery, in cents.
  final int codCents;

  /// Delivery charge, in cents.
  final int deliveryChargeCents;

  /// Parcel weight in kilograms.
  final double weightKg;

  /// When the order was created, in UTC.
  final DateTime createdAt;

  /// Who sends it and where it is picked up.
  final OrderMerchant merchant;

  /// Who receives it and where it is delivered.
  final OrderCustomer customer;

  /// A copy with [status] replaced, for live status updates.
  Order withStatus(OrderStatus status) => Order(
    id: id,
    status: status,
    codCents: codCents,
    deliveryChargeCents: deliveryChargeCents,
    weightKg: weightKg,
    createdAt: createdAt,
    merchant: merchant,
    customer: customer,
  );

  /// The list row for this order, for orders the list did not return.
  OrderSummary toSummary() => OrderSummary(
    id: id,
    status: status,
    customerName: customer.name,
    destinationCity: customer.destinationCity,
    codCents: codCents,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    id,
    status,
    codCents,
    deliveryChargeCents,
    weightKg,
    createdAt,
    merchant,
    customer,
  ];
}

/// The sending merchant on an [Order].
class OrderMerchant extends Equatable {
  /// Creates the merchant details.
  const OrderMerchant({
    required this.name,
    required this.code,
    required this.pickupAddress,
    required this.originCity,
    required this.originWarehouse,
  });

  /// Shop name.
  final String name;

  /// Merchant code, such as `MC-0002`.
  final String code;

  /// Where the rider collects the parcel.
  final String pickupAddress;

  /// City of the pickup.
  final String originCity;

  /// First warehouse the parcel goes to.
  final String originWarehouse;

  @override
  List<Object?> get props => [
    name,
    code,
    pickupAddress,
    originCity,
    originWarehouse,
  ];
}

/// The receiving customer on an [Order].
class OrderCustomer extends Equatable {
  /// Creates the customer details.
  const OrderCustomer({
    required this.name,
    required this.city,
    required this.phone,
    required this.destinationCity,
    required this.destinationWarehouse,
    this.email,
  });

  /// Customer name.
  final String name;

  /// Customer's home city.
  final String city;

  /// Contact email, if the customer gave one.
  final String? email;

  /// Contact phone, such as `0720003057`.
  final String phone;

  /// Delivery city.
  final String destinationCity;

  /// Last warehouse before delivery.
  final String destinationWarehouse;

  @override
  List<Object?> get props => [
    name,
    city,
    email,
    phone,
    destinationCity,
    destinationWarehouse,
  ];
}
