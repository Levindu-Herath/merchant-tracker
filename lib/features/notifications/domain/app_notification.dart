import 'package:equatable/equatable.dart';

import '../../orders/domain/order_status.dart';

/// One entry in the inbox, from `users/{uid}/notifications/{id}`.
///
/// Written by the status function; the app may only flip [read].
class AppNotification extends Equatable {
  /// Creates a notification.
  const AppNotification({
    required this.id,
    required this.orderId,
    required this.title,
    required this.body,
    required this.toStatus,
    required this.read,
    required this.createdAt,
  });

  /// Firestore document ID.
  final String id;

  /// The order it is about, e.g. CF0003034.
  final String orderId;

  /// "Order CF0003034 updated".
  final String title;

  /// The new status label, e.g. "Out for Delivery".
  final String body;

  /// The status the order moved to.
  final OrderStatus toStatus;

  /// Whether the user has opened it.
  final bool read;

  /// When it was written, in UTC.
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    orderId,
    title,
    body,
    toStatus,
    read,
    createdAt,
  ];
}
