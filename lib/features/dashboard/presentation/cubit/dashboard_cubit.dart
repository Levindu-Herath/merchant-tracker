import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/dashboard_repository.dart';
import '../../domain/dashboard_summary.dart';

part 'dashboard_state.dart';

/// Loads the Dashboard totals.
///
/// [load] shows the shimmer and is also Retry; [refresh] is for pull to
/// refresh and keeps the current cards on screen while it runs.
class DashboardCubit extends Cubit<DashboardState> {
  /// Creates the cubit. Call [load] to start.
  DashboardCubit(this._repository) : super(const DashboardInitial());

  final DashboardRepository _repository;

  /// Loads from scratch. Ignored while a load is already running.
  Future<void> load() async {
    if (state is DashboardLoading) return;
    emit(const DashboardLoading());
    await _fetch();
  }

  /// Reloads without the loading state, for pull to refresh.
  Future<void> refresh() => _fetch();

  Future<void> _fetch() async {
    final result = await _repository.getSummary();
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) when value.ordersCount == 0 => const DashboardEmpty(),
      Ok(:final value) => DashboardLoaded(value),
      Err(:final failure) => DashboardFailure(failure),
    });
  }
}
