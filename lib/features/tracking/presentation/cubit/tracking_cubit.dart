import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../orders/domain/order_repository.dart';
import '../../../orders/domain/order_status.dart';
import '../../domain/tracking.dart';
import '../../domain/tracking_repository.dart';

part 'tracking_state.dart';

/// The tracking map of one order. Reloads when the order's status changes
/// in Firestore while the screen is open.
class TrackingCubit extends Cubit<TrackingState> {
  /// Creates the cubit. Call [load] to fetch.
  TrackingCubit(this._tracking, this._orders) : super(const TrackingInitial());

  final TrackingRepository _tracking;
  final OrderRepository _orders;

  String? _id;

  /// The order's live status from Firestore, once known.
  OrderStatus? _live;

  /// Bumped on every fetch, so an older answer never replaces a newer one.
  int _request = 0;
  StreamSubscription<Result<Map<String, OrderStatus>>>? _subscription;

  /// Fetches tracking of order [id]. With [merchantId], follows its live
  /// status and reloads whenever it changes.
  Future<void> load(String id, {String? merchantId}) async {
    _id = id;
    _live = null;
    await _subscription?.cancel();
    _subscription = null;
    // Closed while cancelling: emitting or listening now would fail or leak.
    if (isClosed) return;
    if (merchantId != null) {
      _subscription = _orders.watchStatuses(merchantId).listen(_onLive);
    }
    emit(const TrackingLoading());
    await _fetch();
  }

  /// Fetches again after a failure.
  Future<void> retry() async {
    if (_id == null) return;
    emit(const TrackingLoading());
    await _fetch();
  }

  Future<void> _fetch() async {
    final id = _id!;
    final request = ++_request;
    final result = await _tracking.getTracking(id);
    if (isClosed || request != _request) return;
    final current = state;
    emit(switch (result) {
      Ok(value: final tracking?) => TrackingLoaded(
        tracking,
        status: _statusOf(tracking),
      ),
      Ok() => const TrackingNotStarted(),
      // A failed reload keeps the map on screen with the latest status.
      Err() when current is TrackingLoaded => TrackingLoaded(
        current.tracking,
        status: _statusOf(current.tracking),
      ),
      Err(:final failure) => TrackingFailure(failure),
    });
  }

  void _onLive(Result<Map<String, OrderStatus>> result) {
    // A failing live stream only stops reloads; the map stays as loaded.
    if (result case Ok(:final value)) {
      final live = value[_id];
      if (live == null || live == _live) return;
      final previous = _live;
      _live = live;
      if (previous != null) {
        // The status moved while the screen is open: fetch the new route.
        _fetch();
      } else if (state case final TrackingLoaded loaded
          when loaded.status != live) {
        // The first live value is just the current status: correct the chip.
        emit(TrackingLoaded(loaded.tracking, status: live));
      }
    }
  }

  /// Firestore's status when known; otherwise the newest checkpoint's.
  OrderStatus _statusOf(Tracking tracking) =>
      _live ?? tracking.latestStatus ?? OrderStatus.unknown;

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
