import 'package:equatable/equatable.dart';

/// Where an invoice is in the payout flow.
enum InvoiceStatus {
  /// Raised, waiting for approval.
  pending('pending', 'Pending'),

  /// Approved for payout.
  approved('approved', 'Approved'),

  /// Money deposited.
  deposited('deposited', 'Deposited'),

  /// Paid to the merchant.
  paid('paid', 'Paid'),

  /// A code this app version does not know.
  unknown('unknown', 'Unknown');

  const InvoiceStatus(this.code, this.label);

  /// The API code, such as `deposited`.
  final String code;

  /// Label for the UI.
  final String label;

  /// The status for an API [code], or [unknown] if the code is not known.
  static InvoiceStatus fromCode(String? code) {
    final normalised = code?.trim().toLowerCase();
    for (final status in values) {
      if (status.code == normalised) return status;
    }
    return unknown;
  }
}

/// One step of an order's invoice, as on the Invoice History tab.
class Invoice extends Equatable {
  /// Creates an invoice step.
  const Invoice({
    required this.status,
    required this.amountCents,
    required this.actorName,
    required this.actorRole,
    required this.createdAt,
  });

  /// Where the invoice is.
  final InvoiceStatus status;

  /// Amount, in cents.
  final int amountCents;

  /// Who made the change, such as "Demo Admin".
  final String actorName;

  /// Their role, such as "Super Admin".
  final String actorRole;

  /// When it happened, in UTC.
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    status,
    amountCents,
    actorName,
    actorRole,
    createdAt,
  ];
}
