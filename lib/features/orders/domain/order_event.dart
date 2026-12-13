import 'package:equatable/equatable.dart';

import 'order_status.dart';

/// One step in an order's history: the status it moved to, and who did it.
///
/// Comes from the REST history and from live Firestore `events`; both map
/// to this, so the history screen can merge them.
class OrderEvent extends Equatable {
  /// Creates an event.
  const OrderEvent({
    required this.status,
    required this.note,
    required this.actorName,
    required this.actorRole,
    required this.createdAt,
  });

  /// The status the order moved to.
  final OrderStatus status;

  /// What happened, such as "Delivered. Collected COD". Empty if none.
  final String note;

  /// Who made the change, such as "Hub Operator".
  final String actorName;

  /// Their role, such as "Warehouse Staff".
  final String actorRole;

  /// When it happened, in UTC.
  final DateTime createdAt;

  @override
  List<Object?> get props => [status, note, actorName, actorRole, createdAt];
}
