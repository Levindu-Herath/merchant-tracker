part of 'order_list_bloc.dart';

/// Something that happened on the orders list.
sealed class OrderListEvent extends Equatable {
  const OrderListEvent();

  @override
  List<Object?> get props => [];
}

/// The screen opened for [status] (null for all orders). With a
/// [merchantId], live status changes patch the rows.
final class OrderListStarted extends OrderListEvent {
  /// Creates the event.
  const OrderListStarted({this.status, this.merchantId});

  /// Filter, or null for every status.
  final OrderStatus? status;

  /// Whose live statuses to follow.
  final String? merchantId;

  @override
  List<Object?> get props => [status, merchantId];
}

/// Pull to refresh or Retry: reload from page 1, keeping the search.
final class OrderListRefreshed extends OrderListEvent {
  /// Creates the event. [done] completes when the reload finishes, so the
  /// refresh spinner can stop even when nothing changed.
  const OrderListRefreshed({this.done});

  /// Completed when the reload has finished.
  final Completer<void>? done;
}

/// The list scrolled near its end, or "Load more" was tapped.
final class OrderListNextPageRequested extends OrderListEvent {
  /// Creates the event.
  const OrderListNextPageRequested();
}

/// The search text changed. Runs after a short pause in typing.
final class OrderSearchChanged extends OrderListEvent {
  /// Creates the event.
  const OrderSearchChanged(this.query);

  /// Order ID or customer name, or part of one.
  final String query;

  @override
  List<Object?> get props => [query];
}

/// Live statuses from Firestore, keyed by order ID.
final class OrderStatusPatched extends OrderListEvent {
  /// Creates the event.
  const OrderStatusPatched(this.statuses);

  /// Latest status of each order.
  final Map<String, OrderStatus> statuses;

  @override
  List<Object?> get props => [statuses];
}
