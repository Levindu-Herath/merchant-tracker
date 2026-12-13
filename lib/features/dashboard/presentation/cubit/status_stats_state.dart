part of 'status_stats_cubit.dart';

/// What Status Statistics shows.
sealed class StatusStatsState extends Equatable {
  const StatusStatsState();

  @override
  List<Object?> get props => [];
}

/// Before the first load.
final class StatusStatsInitial extends StatusStatsState {
  /// Creates the state.
  const StatusStatsInitial();
}

/// First load or Retry running: shimmer.
final class StatusStatsLoading extends StatusStatsState {
  /// Creates the state.
  const StatusStatsLoading();
}

/// Rows ready.
final class StatusStatsLoaded extends StatusStatsState {
  /// Creates the state.
  const StatusStatsLoaded({
    required this.rows,
    this.expanded = const {},
    this.showAll = false,
  });

  /// Every row, in API order.
  final List<StatusSummary> rows;

  /// Rows that are open.
  final Set<OrderStatus> expanded;

  /// Whether "see more" was tapped.
  final bool showAll;

  /// Rows to draw now.
  List<StatusSummary> get visibleRows => showAll || !hasMore
      ? rows
      : rows.take(StatusStatsCubit.collapsedCount).toList();

  /// Whether some rows are hidden behind "see more".
  bool get hasMore => rows.length > StatusStatsCubit.collapsedCount;

  /// A copy with the given fields replaced.
  StatusStatsLoaded copyWith({Set<OrderStatus>? expanded, bool? showAll}) =>
      StatusStatsLoaded(
        rows: rows,
        expanded: expanded ?? this.expanded,
        showAll: showAll ?? this.showAll,
      );

  @override
  List<Object?> get props => [rows, expanded, showAll];
}

/// No statuses came back.
final class StatusStatsEmpty extends StatusStatsState {
  /// Creates the state.
  const StatusStatsEmpty();
}

/// Loading failed.
final class StatusStatsFailure extends StatusStatsState {
  /// Creates the state.
  const StatusStatsFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
