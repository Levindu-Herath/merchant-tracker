import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/order_repository.dart';
import '../../domain/order_status.dart';
import '../../domain/order_summary.dart';

part 'order_list_event.dart';
part 'order_list_state.dart';

/// The orders list for one status filter (or all), with paging, a local
/// search, and live status patches from Firestore.
///
/// For a status filter, the list is reconciled with the live statuses: the
/// mock API's filtered pages do not know about status changes, so orders
/// that moved out are dropped and orders that moved in are fetched by ID
/// and put at the top.
class OrderListBloc extends Bloc<OrderListEvent, OrderListState> {
  /// Creates the bloc. Add [OrderListStarted] to load.
  ///
  /// [searchDebounce] is how long typing must pause before the search
  /// runs; [pageSize] is the `limit` sent to the API.
  OrderListBloc(
    this._repository, {
    this.searchDebounce = const Duration(milliseconds: 300),
    this.pageSize = 20,
  }) : super(const OrderListInitial()) {
    on<OrderListStarted>(_onStarted, transformer: restartable());
    // sequential, not droppable: a dropped event would never complete its
    // `done` and the refresh spinner would hang.
    on<OrderListRefreshed>(_onRefreshed, transformer: sequential());
    on<OrderListNextPageRequested>(_onNextPage, transformer: droppable());
    on<OrderSearchChanged>(_onSearch, transformer: restartable());
    // sequential: a snapshot may fetch orders, and the next must see them.
    on<OrderStatusPatched>(_onPatched, transformer: sequential());
  }

  final OrderRepository _repository;

  /// Pause after the last keystroke before searching.
  final Duration searchDebounce;

  /// Rows per page.
  final int pageSize;

  OrderStatus? _filter;
  String _query = '';

  /// Latest live status per order ID, applied to every page as it loads.
  Map<String, OrderStatus> _live = const {};
  StreamSubscription<Result<Map<String, OrderStatus>>>? _liveSubscription;

  /// Whether the next live snapshot reconciles fully (set by each load).
  bool _reconcilePending = false;

  /// Counts loads, so a fetch that outlives its load is dropped.
  int _loads = 0;

  Future<void> _onStarted(
    OrderListStarted event,
    Emitter<OrderListState> emit,
  ) async {
    _filter = event.status;
    _query = '';
    _loads++;
    await _liveSubscription?.cancel();
    final merchantId = event.merchantId;
    if (merchantId != null) {
      _liveSubscription = _repository.watchStatuses(merchantId).listen((r) {
        // A failing live stream only stops the chips updating; the list
        // itself still works, so there is nothing to show for it.
        if (r case Ok(:final value)) add(OrderStatusPatched(value));
      });
    }
    emit(OrderListLoading(filter: _filter));
    emit(await _firstPage());
    _reconcilePending = true;
  }

  Future<void> _onRefreshed(
    OrderListRefreshed event,
    Emitter<OrderListState> emit,
  ) async {
    try {
      final current = state;
      if (current is OrderListInitial) return;
      _loads++;
      // A loaded list stays on screen under the refresh spinner; the
      // empty and error views swap to the skeleton.
      if (current is! OrderListLoaded) emit(OrderListLoading(filter: _filter));
      emit(await _firstPage());
      _reconcilePending = true;
    } finally {
      event.done?.complete();
    }
  }

  /// Loads page 1 and reconciles it with the live statuses.
  Future<OrderListState> _firstPage() async {
    final result = await _repository.getOrders(
      status: _filter,
      limit: pageSize,
    );
    switch (result) {
      case Err(:final failure):
        return OrderListFailure(failure, filter: _filter);
      case Ok(value: final page):
        var items = _withoutMovedOut(_patched(page.items));
        // Orders on later pages may be the "missing" ones, so only add
        // once the list is complete.
        if (!page.hasMore) items = [...await _fetchMissing(items), ...items];
        if (items.isEmpty && !page.hasMore) {
          return OrderListEmpty(filter: _filter);
        }
        return OrderListLoaded(
          filter: _filter,
          items: items,
          page: page.page,
          hasMore: page.hasMore,
          query: _query,
        );
    }
  }

  Future<void> _onNextPage(
    OrderListNextPageRequested event,
    Emitter<OrderListState> emit,
  ) async {
    final current = state;
    if (current is! OrderListLoaded || !current.hasMore) return;
    final load = _loads;
    emit(current.copyWith(loadingMore: true, clearLoadMoreFailure: true));

    final result = await _repository.getOrders(
      status: _filter,
      page: current.page + 1,
      limit: pageSize,
    );
    // Rows may have been patched or searched while the page loaded.
    final latest = state is OrderListLoaded
        ? state as OrderListLoaded
        : current;
    switch (result) {
      case Ok(value: final page):
        final known = {for (final o in latest.items) o.id};
        final fresh = page.items.where((o) => !known.contains(o.id));
        emit(
          latest.copyWith(
            items: [...latest.items, ..._withoutMovedOut(_patched(fresh))],
            page: page.page,
            hasMore: page.hasMore,
            loadingMore: false,
          ),
        );
        // The list is complete now: add the live matches it lacks.
        if (!page.hasMore) await _addMissing(emit, load);
      case Err(:final failure):
        emit(latest.copyWith(loadingMore: false, loadMoreFailure: failure));
    }
  }

  Future<void> _onSearch(
    OrderSearchChanged event,
    Emitter<OrderListState> emit,
  ) async {
    // restartable() cancels this handler when the next keystroke arrives,
    // so only a pause of [searchDebounce] reaches the emit.
    await Future<void>.delayed(searchDebounce);
    if (emit.isDone) return;
    _query = event.query.trim();
    final current = state;
    if (current is OrderListLoaded) emit(current.copyWith(query: _query));
  }

  /// Applies a live snapshot.
  ///
  /// The first snapshot after a load reconciles fully: rows that moved out
  /// of the filter go. Later ones only change chips, so nothing vanishes
  /// under the user's finger. Both add live matches the list lacks.
  Future<void> _onPatched(
    OrderStatusPatched event,
    Emitter<OrderListState> emit,
  ) async {
    _live = event.statuses;
    final current = state;
    final List<OrderSummary> rows;
    switch (current) {
      case OrderListLoaded(:final items):
        rows = items;
      case OrderListEmpty():
        rows = const [];
      case OrderListInitial() || OrderListLoading() || OrderListFailure():
        // The load still to come reads [_live] itself.
        return;
    }
    final full = _reconcilePending;
    _reconcilePending = false;
    var items = _patched(rows);
    if (full) items = _withoutMovedOut(items);
    final next = _showing(items);
    if (next != null) emit(next);
    await _addMissing(emit, _loads);
  }

  /// Fetches live matches missing from the list and puts them at the top.
  ///
  /// Does nothing while more pages remain, or if a new load started
  /// during the fetch (that load adds them itself).
  Future<void> _addMissing(Emitter<OrderListState> emit, int load) async {
    final current = state;
    final rows = switch (current) {
      OrderListLoaded(:final items, hasMore: false) => items,
      OrderListEmpty() => const <OrderSummary>[],
      _ => null,
    };
    if (rows == null) return;
    final added = await _fetchMissing(rows);
    if (added.isEmpty || load != _loads || emit.isDone) return;

    // The list may have changed during the fetch.
    final latest = state;
    final now = switch (latest) {
      OrderListLoaded(:final items) => items,
      OrderListEmpty() => const <OrderSummary>[],
      _ => null,
    };
    if (now == null) return;
    final known = {for (final o in now) o.id};
    final fresh = _withoutMovedOut(
      _patched(added.where((o) => !known.contains(o.id))),
    );
    if (fresh.isEmpty) return;
    final next = _showing([...fresh, ...now]);
    if (next != null) emit(next);
  }

  /// Fetches, in parallel, each order whose live status matches the filter
  /// but that [rows] lacks. Failures are logged and skipped.
  Future<List<OrderSummary>> _fetchMissing(List<OrderSummary> rows) async {
    final filter = _filter;
    if (filter == null) return const [];
    final known = {for (final o in rows) o.id};
    final ids = [
      for (final MapEntry(key: id, value: status) in _live.entries)
        if (status == filter && !known.contains(id)) id,
    ];
    if (ids.isEmpty) return const [];
    final fetched = await Future.wait(ids.map(_fetchRow));
    return fetched.nonNulls.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<OrderSummary?> _fetchRow(String id) async {
    final result = await _repository.getOrder(id);
    switch (result) {
      case Ok(value: final order):
        final summary = order.toSummary();
        final live = _live[id];
        return live == null ? summary : summary.withStatus(live);
      case Err(:final failure):
        AppLogger.error(
          'Could not add live order $id to the list',
          error: failure,
          name: 'orders',
        );
        return null;
    }
  }

  /// The state that shows [items], from the current Loaded or Empty state;
  /// null if the list is in neither.
  OrderListState? _showing(List<OrderSummary> items) {
    return switch (state) {
      OrderListLoaded(hasMore: false) when items.isEmpty => OrderListEmpty(
        filter: _filter,
      ),
      final OrderListLoaded loaded => loaded.copyWith(items: items),
      OrderListEmpty() when items.isNotEmpty => OrderListLoaded(
        filter: _filter,
        items: items,
        page: 1,
        hasMore: false,
        query: _query,
      ),
      _ => null,
    };
  }

  /// [rows] without those whose live status is outside the filter.
  List<OrderSummary> _withoutMovedOut(List<OrderSummary> rows) {
    final filter = _filter;
    if (filter == null) return rows;
    return [
      for (final row in rows)
        if ((_live[row.id] ?? filter) == filter) row,
    ];
  }

  List<OrderSummary> _patched(Iterable<OrderSummary> rows) => [
    for (final row in rows)
      switch (_live[row.id]) {
        final live? when live != row.status => row.withStatus(live),
        _ => row,
      },
  ];

  @override
  Future<void> close() async {
    await _liveSubscription?.cancel();
    return super.close();
  }
}
