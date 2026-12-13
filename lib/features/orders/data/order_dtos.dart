import 'package:json_annotation/json_annotation.dart';

import '../domain/invoice.dart';
import '../domain/order.dart';
import '../domain/order_event.dart';
import '../domain/order_page.dart';
import '../domain/order_status.dart';
import '../domain/order_summary.dart';

part 'order_dtos.g.dart';

// JSON shapes of the orders endpoints in the REST API contract. Every DTO
// parses with `checked: true`, so a missing or mistyped field fails with its
// key, and maps to a domain entity with `toEntity()`. Unknown status codes
// become `unknown` instead of failing. Dates are kept in UTC.

/// One row of `GET /v1/orders`.
@JsonSerializable(checked: true, createToJson: false)
class OrderSummaryDto {
  /// Creates the DTO.
  const OrderSummaryDto({
    required this.id,
    required this.status,
    required this.customerName,
    required this.destinationCity,
    required this.codCents,
    required this.createdAt,
  });

  /// Parses one row.
  factory OrderSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$OrderSummaryDtoFromJson(json);

  /// Order ID.
  final String id;

  /// API status code.
  final String status;

  /// Customer name.
  final String customerName;

  /// Delivery city.
  final String destinationCity;

  /// COD, in cents.
  final int codCents;

  /// Creation time.
  final DateTime createdAt;

  /// Maps to the domain entity.
  OrderSummary toEntity() => OrderSummary(
    id: id,
    status: OrderStatus.fromCode(status),
    customerName: customerName,
    destinationCity: destinationCity,
    codCents: codCents,
    createdAt: createdAt.toUtc(),
  );
}

/// `meta` of `GET /v1/orders`.
@JsonSerializable(checked: true, createToJson: false)
class PageMetaDto {
  /// Creates the DTO.
  const PageMetaDto({
    required this.page,
    required this.limit,
    required this.total,
    required this.hasMore,
  });

  /// Parses `meta`.
  factory PageMetaDto.fromJson(Map<String, dynamic> json) =>
      _$PageMetaDtoFromJson(json);

  /// Page number.
  final int page;

  /// Page size.
  final int limit;

  /// Rows across all pages.
  final int total;

  /// Whether another page follows.
  final bool hasMore;
}

/// A whole `GET /v1/orders` response: rows plus paging.
class OrderPageDto {
  /// Creates the DTO.
  const OrderPageDto({required this.items, required this.meta});

  /// The rows.
  final List<OrderSummaryDto> items;

  /// Paging.
  final PageMetaDto meta;

  /// Maps to the domain entity.
  OrderPage toEntity() => OrderPage(
    items: [for (final item in items) item.toEntity()],
    page: meta.page,
    limit: meta.limit,
    total: meta.total,
    hasMore: meta.hasMore,
  );
}

/// `data` of `GET /v1/orders/{id}`.
@JsonSerializable(checked: true, createToJson: false)
class OrderDto {
  /// Creates the DTO.
  const OrderDto({
    required this.id,
    required this.status,
    required this.codCents,
    required this.deliveryChargeCents,
    required this.weightKg,
    required this.createdAt,
    required this.merchant,
    required this.customer,
  });

  /// Parses the order.
  factory OrderDto.fromJson(Map<String, dynamic> json) =>
      _$OrderDtoFromJson(json);

  /// Order ID.
  final String id;

  /// API status code.
  final String status;

  /// COD, in cents.
  final int codCents;

  /// Delivery charge, in cents.
  final int deliveryChargeCents;

  /// Weight in kilograms.
  final double weightKg;

  /// Creation time.
  final DateTime createdAt;

  /// Merchant details.
  final OrderMerchantDto merchant;

  /// Customer details.
  final OrderCustomerDto customer;

  /// Maps to the domain entity.
  Order toEntity() => Order(
    id: id,
    status: OrderStatus.fromCode(status),
    codCents: codCents,
    deliveryChargeCents: deliveryChargeCents,
    weightKg: weightKg,
    createdAt: createdAt.toUtc(),
    merchant: merchant.toEntity(),
    customer: customer.toEntity(),
  );
}

/// `merchant` inside an order.
@JsonSerializable(checked: true, createToJson: false)
class OrderMerchantDto {
  /// Creates the DTO.
  const OrderMerchantDto({
    required this.name,
    required this.code,
    required this.pickupAddress,
    required this.originCity,
    required this.originWarehouse,
  });

  /// Parses the merchant.
  factory OrderMerchantDto.fromJson(Map<String, dynamic> json) =>
      _$OrderMerchantDtoFromJson(json);

  /// Shop name.
  final String name;

  /// Merchant code.
  final String code;

  /// Pickup address.
  final String pickupAddress;

  /// Pickup city.
  final String originCity;

  /// First warehouse.
  final String originWarehouse;

  /// Maps to the domain entity.
  OrderMerchant toEntity() => OrderMerchant(
    name: name,
    code: code,
    pickupAddress: pickupAddress,
    originCity: originCity,
    originWarehouse: originWarehouse,
  );
}

/// `customer` inside an order.
@JsonSerializable(checked: true, createToJson: false)
class OrderCustomerDto {
  /// Creates the DTO.
  const OrderCustomerDto({
    required this.name,
    required this.city,
    required this.phone,
    required this.destinationCity,
    required this.destinationWarehouse,
    this.email,
  });

  /// Parses the customer.
  factory OrderCustomerDto.fromJson(Map<String, dynamic> json) =>
      _$OrderCustomerDtoFromJson(json);

  /// Customer name.
  final String name;

  /// Home city.
  final String city;

  /// Email, optional.
  final String? email;

  /// Phone.
  final String phone;

  /// Delivery city.
  final String destinationCity;

  /// Last warehouse.
  final String destinationWarehouse;

  /// Maps to the domain entity. A blank email becomes null.
  OrderCustomer toEntity() => OrderCustomer(
    name: name,
    city: city,
    email: (email?.trim().isEmpty ?? true) ? null : email!.trim(),
    phone: phone,
    destinationCity: destinationCity,
    destinationWarehouse: destinationWarehouse,
  );
}

/// One item of `GET /v1/orders/{id}/history`.
@JsonSerializable(checked: true, createToJson: false)
class OrderEventDto {
  /// Creates the DTO.
  const OrderEventDto({
    required this.status,
    required this.actorName,
    required this.actorRole,
    required this.createdAt,
    this.note,
  });

  /// Parses one event.
  factory OrderEventDto.fromJson(Map<String, dynamic> json) =>
      _$OrderEventDtoFromJson(json);

  /// API status code the order moved to.
  final String status;

  /// What happened, optional.
  final String? note;

  /// Who did it.
  final String actorName;

  /// Their role.
  final String actorRole;

  /// When.
  final DateTime createdAt;

  /// Maps to the domain entity.
  OrderEvent toEntity() => OrderEvent(
    status: OrderStatus.fromCode(status),
    note: note ?? '',
    actorName: actorName,
    actorRole: actorRole,
    createdAt: createdAt.toUtc(),
  );
}

/// One item of `GET /v1/orders/{id}/invoices`.
@JsonSerializable(checked: true, createToJson: false)
class InvoiceDto {
  /// Creates the DTO.
  const InvoiceDto({
    required this.status,
    required this.amountCents,
    required this.actorName,
    required this.actorRole,
    required this.createdAt,
  });

  /// Parses one invoice step.
  factory InvoiceDto.fromJson(Map<String, dynamic> json) =>
      _$InvoiceDtoFromJson(json);

  /// API invoice status code.
  final String status;

  /// Amount, in cents.
  final int amountCents;

  /// Who did it.
  final String actorName;

  /// Their role.
  final String actorRole;

  /// When.
  final DateTime createdAt;

  /// Maps to the domain entity.
  Invoice toEntity() => Invoice(
    status: InvoiceStatus.fromCode(status),
    amountCents: amountCents,
    actorName: actorName,
    actorRole: actorRole,
    createdAt: createdAt.toUtc(),
  );
}
