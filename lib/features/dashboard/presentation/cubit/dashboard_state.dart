part of 'dashboard_cubit.dart';

/// What the Dashboard shows.
sealed class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

/// Before the first load.
final class DashboardInitial extends DashboardState {
  /// Creates the state.
  const DashboardInitial();
}

/// First load or Retry running: shimmer.
final class DashboardLoading extends DashboardState {
  /// Creates the state.
  const DashboardLoading();
}

/// Totals ready.
final class DashboardLoaded extends DashboardState {
  /// Creates the state.
  const DashboardLoaded(this.summary);

  /// The totals for the cards.
  final DashboardSummary summary;

  @override
  List<Object?> get props => [summary];
}

/// The merchant has no orders yet.
final class DashboardEmpty extends DashboardState {
  /// Creates the state.
  const DashboardEmpty();
}

/// Loading failed.
final class DashboardFailure extends DashboardState {
  /// Creates the state.
  const DashboardFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
