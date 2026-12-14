import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/order_event.dart';
import '../../domain/order_history.dart';
import '../../domain/order_repository.dart';

part 'order_history_state.dart';

/// The Order History tab: the REST history joined with live Firestore
/// events, newest first, so a status change appears at the top as it
/// happens.
class OrderHistoryCubit extends Cubit<OrderHistoryState> {
  /// Creates the cubit. Call [load] to start.
  OrderHistoryCubit(this._repository) : super(const OrderHistoryInitial());

  final OrderRepository _repository;

  String? _id;
  List<OrderEvent>? _rest;
  List<OrderEvent> _live = const [];
  StreamSubscription<Result<List<OrderEvent>>>? _subscription;

  /// Fetches the history of order [id] and follows its live events.
  Future<void> load(String id) async {
    _id = id;
    _rest = null;
    _live = const [];
    await _subscription?.cancel();
    // Closed while cancelling: emitting or listening now would fail or leak.
    if (isClosed) return;
    emit(const OrderHistoryLoading());
    // Events that arrive before the REST history are kept and merged in.
    _subscription = _repository.watchEvents(id).listen((result) {
      // A failing live stream only stops new events appearing; the REST
      // history is still right.
      if (result case Ok(:final value)) {
        _live = value;
        _emitMerged();
      }
    });
    final result = await _repository.getHistory(id);
    if (isClosed || id != _id) return;
    switch (result) {
      case Ok(:final value):
        _rest = value;
        _emitMerged();
      case Err(:final failure):
        emit(OrderHistoryFailure(failure));
    }
  }

  /// Loads again after a failure.
  Future<void> retry() async {
    final id = _id;
    if (id != null) await load(id);
  }

  void _emitMerged() {
    final rest = _rest;
    if (rest == null || isClosed) return;
    final events = mergeHistory(rest, _live);
    emit(
      events.isEmpty ? const OrderHistoryEmpty() : OrderHistoryLoaded(events),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
