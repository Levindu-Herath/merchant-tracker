part of 'tracking_cubit.dart';

/// What the tracking screen shows.
sealed class TrackingState extends Equatable {
  const TrackingState();

  @override
  List<Object?> get props => [];
}

/// Before [TrackingCubit.load].
final class TrackingInitial extends TrackingState {
  /// Creates the state.
  const TrackingInitial();
}

/// Fetching: a spinner over a blank map.
final class TrackingLoading extends TrackingState {
  /// Creates the state.
  const TrackingLoading();
}

/// The route, the rider and the checkpoints.
final class TrackingLoaded extends TrackingState {
  /// Creates the state.
  const TrackingLoaded(this.tracking, {required this.status});

  /// The tracking data.
  final Tracking tracking;

  /// The order's status: live from Firestore when known.
  final OrderStatus status;

  @override
  List<Object?> get props => [tracking, status];
}

/// Not tracked yet: the API answers 404 until the parcel is picked up.
/// The screen's empty state.
final class TrackingNotStarted extends TrackingState {
  /// Creates the state.
  const TrackingNotStarted();

  /// Shown on screen.
  static const message = 'Tracking starts once the parcel is picked up.';
}

/// Tracking could not be loaded.
final class TrackingFailure extends TrackingState {
  /// Creates the state.
  const TrackingFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
