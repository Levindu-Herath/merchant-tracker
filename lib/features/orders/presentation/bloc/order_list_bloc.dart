import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/order_repository.dart';
import '../../domain/order_status.dart';
import '../../domain/order_summary.dart';

part 'order_list_event.dart';
part 'order_list_state.dart';

/// The orders list for one status filter (or all), with paging, a local
/// search, and live status patches from Firestore.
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
    on<OrderStatusPatched>(_onPatched);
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

  Future<void> _onStarted(
    OrderListStarted event,
    Emitter<OrderListState> emit,
  ) async {
    _filter = event.status;
    _query = '';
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
  }

  Future<void> _onRefreshed(
    OrderListRefreshed event,
    Emitter<OrderListState> emit,
  ) async {
    try {
      final current = state;
      if (current is OrderListInitial) return;
      // A loaded list stays on screen under the refresh spinner; the
      // empty and error views swap to the skeleton.
      if (current is! OrderListLoaded) emit(OrderListLoading(filter: _filter));
      emit(await _firstPage());
    } finally {
      event.done?.complete();
    }
  }

  Future<OrderListState> _firstPage() async {
    final result = await _repository.getOrders(
      status: _filter,
      limit: pageSize,
    );
    return switch (result) {
      Ok(value: final page) when page.items.isEmpty => OrderListEmpty(
        filter: _filter,
      ),
      Ok(value: final page) => OrderListLoaded(
        filter: _filter,
        items: _patched(page.items),
        page: page.page,
        hasMore: page.hasMore,
        query: _query,
      ),
      Err(:final failure) => OrderListFailure(failure, filter: _filter),
    };
  }

  Future<void> _onNextPage(
    OrderListNextPageRequested event,
    Emitter<OrderListState> emit,
  ) async {
    final current = state;
    if (current is! OrderListLoaded || !current.hasMore) return;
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
        emit(
          latest.copyWith(
            items: [
              ...latest.items,
              ..._patched(page.items.where((o) => !known.contains(o.id))),
            ],
            page: page.page,
            hasMore: page.hasMore,
            loadingMore: false,
          ),
        );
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

  void _onPatched(OrderStatusPatched event, Emitter<OrderListState> emit) {
    _live = event.statuses;
    final current = state;
    if (current is! OrderListLoaded) return;
    final items = _patched(current.items);
    // Rows stay even if the new status no longer matches the filter, so
    // nothing vanishes under the user's finger.
    if (!_sameStatuses(items, current.items)) {
      emit(current.copyWith(items: items));
    }
  }

  List<OrderSummary> _patched(Iterable<OrderSummary> rows) => [
    for (final row in rows)
      switch (_live[row.id]) {
        final live? when live != row.status => row.withStatus(live),
        _ => row,
      },
  ];

  static bool _sameStatuses(List<OrderSummary> a, List<OrderSummary> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].status != b[i].status) return false;
    }
    return true;
  }

  @override
  Future<void> close() async {
    await _liveSubscription?.cancel();
    return super.close();
  }
}
