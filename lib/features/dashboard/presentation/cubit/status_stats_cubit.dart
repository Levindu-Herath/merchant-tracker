import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/utils/logger.dart';
import '../../../orders/domain/order_counts.dart';
import '../../../orders/domain/order_repository.dart';
import '../../../orders/domain/order_status.dart';
import '../../domain/dashboard_repository.dart';
import '../../domain/status_summary.dart';

part 'status_stats_state.dart';

/// Loads Status Statistics and tracks which rows are open and whether the
/// rows past the first [collapsedCount] are shown.
///
/// "No of Orders" and "Ratio" come from the live Firestore statuses, the
/// same source as the My Orders tiles, so the two screens always agree.
class StatusStatsCubit extends Cubit<StatusStatsState> {
  /// Creates the cubit. Call [load] to start.
  ///
  /// If no live statuses arrive within [liveTimeout], the mock API's
  /// counts are shown until they do.
  StatusStatsCubit(
    this._repository,
    this._orders, {
    this.liveTimeout = const Duration(seconds: 10),
  }) : super(const StatusStatsInitial());

  final DashboardRepository _repository;
  final OrderRepository _orders;

  /// How long [load] waits for the first live counts.
  final Duration liveTimeout;

  /// Rows shown before "see more".
  static const collapsedCount = 6;

  String? _merchantId;
  StreamSubscription<Result<Map<String, OrderStatus>>>? _subscription;
  Completer<void>? _firstLive;
  OrderCounts? _live;
  List<StatusSummary>? _summary;

  /// Loads from scratch. Ignored while a load is already running.
  ///
  /// With [merchantId], counts follow that merchant's live statuses;
  /// without it, the mock API's counts are shown.
  Future<void> load({String? merchantId}) async {
    if (state is StatusStatsLoading) return;
    if (merchantId != null) _merchantId = merchantId;
    emit(const StatusStatsLoading());
    _watch();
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

  void _watch() {
    final merchantId = _merchantId;
    if (merchantId == null || _subscription != null) return;
    final firstLive = _firstLive = Completer<void>();
    _subscription = _orders.watchStatuses(merchantId).listen((result) {
      switch (result) {
        case Ok(:final value):
          _live = OrderCounts.fromStatuses(value);
        case Err(:final failure):
          // Keep the last counts; the mock's are the fallback before any.
          AppLogger.error(
            'Live status counts failed',
            error: failure,
            name: 'dashboard',
          );
      }
      if (!firstLive.isCompleted) firstLive.complete();
      if (!isClosed && _summary != null && state is! StatusStatsLoading) {
        _show();
      }
    });
  }

  Future<void> _fetch() async {
    final firstLive = _firstLive?.future.timeout(liveTimeout, onTimeout: () {});
    final (result, _) = await (
      _repository.getStatusSummary(),
      firstLive ?? Future<void>.value(),
    ).wait;
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        _summary = value;
        _show();
      case Err(:final failure):
        emit(StatusStatsFailure(failure));
    }
  }

  /// Emits the rows from the mock summary with live counts applied.
  void _show() {
    final summary = _summary;
    if (summary == null) return;
    final live = _live;
    final rows = live == null ? summary : _withLiveCounts(summary, live);
    final previous = state;
    emit(
      rows.isEmpty || (live != null && live.isEmpty)
          ? const StatusStatsEmpty()
          : StatusStatsLoaded(
              rows: rows,
              expanded: previous is StatusStatsLoaded
                  ? previous.expanded
                  : const {},
              showAll: previous is StatusStatsLoaded && previous.showAll,
            ),
    );
  }

  /// [summary] with each count and ratio replaced by the live numbers.
  ///
  /// The delivery charge stays from the mock API: Firestore holds only
  /// each order's status, not its charges, so the mock is the only source.
  /// Statuses with live orders but no mock row are added at the end.
  static List<StatusSummary> _withLiveCounts(
    List<StatusSummary> summary,
    OrderCounts live,
  ) {
    final total = live.total;
    StatusSummary row(OrderStatus status, int deliveryChargeCents) {
      final count = live.of(status);
      return StatusSummary(
        status: status,
        count: count,
        deliveryChargeCents: deliveryChargeCents,
        ratio: total == 0 ? 0 : count / total,
      );
    }

    final known = {for (final r in summary) r.status};
    return [
      for (final r in summary) row(r.status, r.deliveryChargeCents),
      for (final status in OrderStatus.values)
        if (!known.contains(status) && live.of(status) > 0) row(status, 0),
    ];
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
