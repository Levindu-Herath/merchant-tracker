part of 'order_history_cubit.dart';

/// What the Order History tab shows.
sealed class OrderHistoryState extends Equatable {
  const OrderHistoryState();

  @override
  List<Object?> get props => [];
}

/// Before [OrderHistoryCubit.load].
final class OrderHistoryInitial extends OrderHistoryState {
  /// Creates the state.
  const OrderHistoryInitial();
}

/// Fetching: shimmer.
final class OrderHistoryLoading extends OrderHistoryState {
  /// Creates the state.
  const OrderHistoryLoading();
}

/// Status changes, newest first.
final class OrderHistoryLoaded extends OrderHistoryState {
  /// Creates the state.
  const OrderHistoryLoaded(this.events);

  /// The merged history.
  final List<OrderEvent> events;

  @override
  List<Object?> get props => [events];
}

/// No status changes yet.
final class OrderHistoryEmpty extends OrderHistoryState {
  /// Creates the state.
  const OrderHistoryEmpty();
}

/// The history could not be fetched.
final class OrderHistoryFailure extends OrderHistoryState {
  /// Creates the state.
  const OrderHistoryFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
