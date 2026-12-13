import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../orders/domain/order_status.dart';
import '../../domain/dashboard_repository.dart';
import '../../domain/status_summary.dart';

part 'status_stats_state.dart';

/// Loads Status Statistics and tracks which rows are open and whether the
/// rows past the first [collapsedCount] are shown.
class StatusStatsCubit extends Cubit<StatusStatsState> {
  /// Creates the cubit. Call [load] to start.
  StatusStatsCubit(this._repository) : super(const StatusStatsInitial());

  final DashboardRepository _repository;

  /// Rows shown before "see more".
  static const collapsedCount = 6;

  /// Loads from scratch. Ignored while a load is already running.
  Future<void> load() async {
    if (state is StatusStatsLoading) return;
    emit(const StatusStatsLoading());
    await _fetch();
  }

  /// Reloads without the loading state, keeping open rows open.
  Future<void> refresh() => _fetch();

  /// Opens or closes the row for [status].
  void toggle(OrderStatus status) {
    final current = state;
    if (current is! StatusStatsLoaded) return;
    final expanded = {...current.expanded};
    if (!expanded.remove(status)) expanded.add(status);
    emit(current.copyWith(expanded: expanded));
  }

  /// Shows every row, or goes back to the first [collapsedCount].
  void toggleShowAll() {
    final current = state;
    if (current is! StatusStatsLoaded) return;
    emit(current.copyWith(showAll: !current.showAll));
  }

  Future<void> _fetch() async {
    final previous = state;
    final result = await _repository.getStatusSummary();
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) when value.isEmpty => const StatusStatsEmpty(),
      Ok(:final value) => StatusStatsLoaded(
        rows: value,
        expanded: previous is StatusStatsLoaded ? previous.expanded : const {},
        showAll: previous is StatusStatsLoaded && previous.showAll,
      ),
      Err(:final failure) => StatusStatsFailure(failure),
    });
  }
}
