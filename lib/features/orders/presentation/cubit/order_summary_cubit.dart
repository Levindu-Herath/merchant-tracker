import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/order_counts.dart';
import '../../domain/order_repository.dart';
import '../../domain/order_status.dart';

part 'order_summary_state.dart';

/// Live order counts for the My Orders tiles.
///
/// Listens to the merchant's order statuses in Firestore, so a tile number
/// changes the moment an order's status changes.
class OrderSummaryCubit extends Cubit<OrderSummaryState> {
  /// Creates the cubit. Call [watch] to start.
  ///
  /// If nothing arrives within [firstResultTimeout] (offline with nothing
  /// cached), the offline error is shown with Retry.
  OrderSummaryCubit(
    this._repository, {
    this.firstResultTimeout = const Duration(seconds: 15),
  }) : super(const OrderSummaryInitial());

  final OrderRepository _repository;

  /// How long to wait for the first counts.
  final Duration firstResultTimeout;

  StreamSubscription<Result<Map<String, OrderStatus>>>? _subscription;
  Timer? _firstResultTimer;
  String? _merchantId;

  /// Starts listening to [merchantId]'s orders.
  Future<void> watch(String merchantId) async {
    _merchantId = merchantId;
    await _stop();
    // Closed while stopping: emitting or listening now would fail or leak.
    if (isClosed) return;
    emit(const OrderSummaryLoading());
    _firstResultTimer = Timer(firstResultTimeout, () {
      _stop();
      emit(const OrderSummaryFailure(NoConnectionFailure()));
    });
    _subscription = _repository
        .watchStatuses(merchantId)
        .listen(_onResult, onDone: _firstResultTimer?.cancel);
  }

  /// Listens again after a failure.
  Future<void> retry() async {
    final merchantId = _merchantId;
    if (merchantId != null) await watch(merchantId);
  }

  void _onResult(Result<Map<String, OrderStatus>> result) {
    _firstResultTimer?.cancel();
    switch (result) {
      case Ok(:final value):
        final counts = OrderCounts.fromStatuses(value);
        emit(
          counts.isEmpty
              ? const OrderSummaryEmpty()
              : OrderSummaryLoaded(counts),
        );
      case Err(:final failure):
        emit(OrderSummaryFailure(failure));
    }
  }

  Future<void> _stop() async {
    _firstResultTimer?.cancel();
    _firstResultTimer = null;
    await _subscription?.cancel();
    _subscription = null;
  }

  @override
  Future<void> close() async {
    await _stop();
    return super.close();
  }
}
