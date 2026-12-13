import 'package:equatable/equatable.dart';

/// Totals for the Dashboard cards. All money is in whole cents.
class DashboardSummary extends Equatable {
  /// Creates a summary.
  const DashboardSummary({
    required this.ordersCount,
    required this.totalDeliveryChargeCents,
    required this.invoiceValueCents,
    required this.pendingInvoiceCents,
    required this.paidInvoiceCents,
    required this.approvedInvoiceCents,
  });

  /// Number of orders for the merchant.
  final int ordersCount;

  /// Sum of delivery charges.
  final int totalDeliveryChargeCents;

  /// Total value of all invoices.
  final int invoiceValueCents;

  /// Invoices not yet approved.
  final int pendingInvoiceCents;

  /// Invoices paid out.
  final int paidInvoiceCents;

  /// Invoices approved but not yet paid.
  final int approvedInvoiceCents;

  @override
  List<Object?> get props => [
    ordersCount,
    totalDeliveryChargeCents,
    invoiceValueCents,
    pendingInvoiceCents,
    paidInvoiceCents,
    approvedInvoiceCents,
  ];
}
