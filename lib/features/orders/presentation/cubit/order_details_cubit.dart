import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/order.dart';
import '../../domain/order_repository.dart';
import '../../domain/order_status.dart';

part 'order_details_state.dart';

/// One order's details, with its status chip kept live from Firestore.
class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  /// Creates the cubit. Call [load] to fetch.
  OrderDetailsCubit(this._repository) : super(const OrderDetailsInitial());

  final OrderRepository _repository;

  String? _id;

  /// Latest live status for this order, applied whenever details load.
  OrderStatus? _live;
  StreamSubscription<Result<Map<String, OrderStatus>>>? _subscription;

  /// Fetches order [id]. With [merchantId], the status follows live
  /// changes, including ones that arrive before the details do.
  Future<void> load(String id, {String? merchantId}) async {
    _id = id;
    _live = null;
    await _subscription?.cancel();
    _subscription = null;
    // Closed while cancelling: emitting or listening now would fail or leak.
    if (isClosed) return;
    if (merchantId != null) {
      _subscription = _repository.watchStatuses(merchantId).listen(_onLive);
    }
    await _fetch();
  }

  /// Fetches again after a failure. Live updates carry on.
  Future<void> retry() async {
    if (_id == null) return;
    await _fetch();
  }

  Future<void> _fetch() async {
    final id = _id!;
    emit(const OrderDetailsLoading());
    final result = await _repository.getOrder(id);
    if (isClosed || id != _id) return;
    emit(switch (result) {
      Ok(value: final order) => OrderDetailsLoaded(_withLive(order)),
      Err(failure: NotFoundFailure()) => const OrderDetailsNotFound(),
      Err(:final failure) => OrderDetailsFailure(failure),
    });
  }

  void _onLive(Result<Map<String, OrderStatus>> result) {
    // A failing live stream only stops the chip updating; the details
    // already shown are still right as of when they loaded.
    if (result case Ok(:final value)) {
      final live = value[_id];
      if (live == null) return;
      _live = live;
      if (state case OrderDetailsLoaded(:final order)
          when order.status != live) {
        emit(OrderDetailsLoaded(order.withStatus(live)));
      }
    }
  }

  Order _withLive(Order order) => switch (_live) {
    final live? when live != order.status => order.withStatus(live),
    _ => order,
  };

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
