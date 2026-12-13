part of 'order_summary_cubit.dart';

/// What the My Orders grid shows.
sealed class OrderSummaryState extends Equatable {
  const OrderSummaryState();

  @override
  List<Object?> get props => [];
}

/// Before [OrderSummaryCubit.watch].
final class OrderSummaryInitial extends OrderSummaryState {
  /// Creates the state.
  const OrderSummaryInitial();
}

/// Waiting for the first counts: shimmer.
final class OrderSummaryLoading extends OrderSummaryState {
  /// Creates the state.
  const OrderSummaryLoading();
}

/// Counts ready; updated live.
final class OrderSummaryLoaded extends OrderSummaryState {
  /// Creates the state.
  const OrderSummaryLoaded(this.counts);

  /// Orders per status.
  final OrderCounts counts;

  @override
  List<Object?> get props => [counts];
}

/// The merchant has no orders yet. Still listening, so the first order
/// shows up without a reload.
final class OrderSummaryEmpty extends OrderSummaryState {
  /// Creates the state.
  const OrderSummaryEmpty();
}

/// Listening failed, for example permission denied or offline.
final class OrderSummaryFailure extends OrderSummaryState {
  /// Creates the state.
  const OrderSummaryFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
