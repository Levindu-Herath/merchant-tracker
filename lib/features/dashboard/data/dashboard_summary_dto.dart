import 'package:json_annotation/json_annotation.dart';

import '../domain/dashboard_summary.dart';

part 'dashboard_summary_dto.g.dart';

/// JSON shape of `GET /v1/dashboard/summary` `data`.
@JsonSerializable(checked: true, createToJson: false)
class DashboardSummaryDto {
  /// Creates the DTO. Every field is required.
  const DashboardSummaryDto({
    required this.ordersCount,
    required this.totalDeliveryChargeCents,
    required this.invoiceValueCents,
    required this.pendingInvoiceCents,
    required this.paidInvoiceCents,
    required this.approvedInvoiceCents,
  });

  /// Parses the `data` object. Throws [CheckedFromJsonException] on a
  /// missing or mistyped field.
  factory DashboardSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$DashboardSummaryDtoFromJson(json);

  /// Number of orders.
  final int ordersCount;

  /// Delivery charges, in cents.
  final int totalDeliveryChargeCents;

  /// Invoice value, in cents.
  final int invoiceValueCents;

  /// Pending invoices, in cents.
  final int pendingInvoiceCents;

  /// Paid invoices, in cents.
  final int paidInvoiceCents;

  /// Approved invoices, in cents.
  final int approvedInvoiceCents;

  /// Maps to the domain entity.
  DashboardSummary toEntity() => DashboardSummary(
    ordersCount: ordersCount,
    totalDeliveryChargeCents: totalDeliveryChargeCents,
    invoiceValueCents: invoiceValueCents,
    pendingInvoiceCents: pendingInvoiceCents,
    paidInvoiceCents: paidInvoiceCents,
    approvedInvoiceCents: approvedInvoiceCents,
  );
}
