part of 'order_details_cubit.dart';

/// What the order details sheet shows.
sealed class OrderDetailsState extends Equatable {
  const OrderDetailsState();

  @override
  List<Object?> get props => [];
}

/// Before [OrderDetailsCubit.load].
final class OrderDetailsInitial extends OrderDetailsState {
  /// Creates the state.
  const OrderDetailsInitial();
}

/// Fetching: shimmer.
final class OrderDetailsLoading extends OrderDetailsState {
  /// Creates the state.
  const OrderDetailsLoading();
}

/// The order, with its latest known status.
final class OrderDetailsLoaded extends OrderDetailsState {
  /// Creates the state.
  const OrderDetailsLoaded(this.order);

  /// The order shown.
  final Order order;

  @override
  List<Object?> get props => [order];
}

/// The API has no such order (404): the details screen's empty state.
/// Retrying cannot help, so the sheet offers Back instead.
final class OrderDetailsNotFound extends OrderDetailsState {
  /// Creates the state.
  const OrderDetailsNotFound();

  /// The message shown, the same as [NotFoundFailure]'s.
  String get message => const NotFoundFailure().message;
}

/// Anything else went wrong; Retry can help.
final class OrderDetailsFailure extends OrderDetailsState {
  /// Creates the state.
  const OrderDetailsFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
