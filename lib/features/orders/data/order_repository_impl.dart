import 'dart:async';

import '../../../core/error/failures.dart';
import '../../../core/error/firebase_failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/invoice.dart';
import '../domain/order.dart';
import '../domain/order_event.dart';
import '../domain/order_page.dart';
import '../domain/order_repository.dart';
import '../domain/order_status.dart';
import 'order_live_data_source.dart';
import 'order_remote_data_source.dart';

/// [OrderRepository] over the REST mock and Firestore. Catches everything
/// and returns a [Failure].
class OrderRepositoryImpl implements OrderRepository {
  /// Creates the repository.
  OrderRepositoryImpl({required this._remote, required this._live});

  final OrderRemoteDataSource _remote;
  final OrderLiveDataSource _live;

  /// The `status` query value for every status.
  static const allStatuses = 'all';

  @override
  Future<Result<OrderPage>> getOrders({
    OrderStatus? status,
    int page = 1,
    int limit = 20,
  }) => _guard('getOrders', () async {
    final dto = await _remote.fetchOrders(
      status: status?.code ?? allStatuses,
      page: page,
      limit: limit,
    );
    return dto.toEntity();
  });

  @override
  Future<Result<Order>> getOrder(String id) =>
      _guard('getOrder', () async => (await _remote.fetchOrder(id)).toEntity());

  @override
  Future<Result<List<OrderEvent>>> getHistory(String id) =>
      _guard('getHistory', () async {
        final events = [
          for (final dto in await _remote.fetchHistory(id)) dto.toEntity(),
        ];
        return _newestFirst(events, (e) => e.createdAt);
      });

  @override
  Future<Result<List<Invoice>>> getInvoices(String id) =>
      _guard('getInvoices', () async {
        final invoices = [
          for (final dto in await _remote.fetchInvoices(id)) dto.toEntity(),
        ];
        return _newestFirst(invoices, (i) => i.createdAt);
      });

  @override
  Stream<Result<Map<String, OrderStatus>>> watchStatuses(String merchantId) =>
      _guardStream('watchStatuses', _live.watchStatuses(merchantId));

  @override
  Stream<Result<List<OrderEvent>>> watchEvents(String id) =>
      _guardStream('watchEvents', _live.watchEvents(id));

  /// Sorts newest first. Stable, so items with the same time keep the
  /// server's order.
  static List<T> _newestFirst<T>(List<T> items, DateTime Function(T) at) {
    final indexed = items.indexed.toList()
      ..sort((a, b) {
        final byTime = at(b.$2).compareTo(at(a.$2));
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [for (final (_, item) in indexed) item];
  }

  Future<Result<T>> _guard<T>(String op, Future<T> Function() run) async {
    try {
      return Ok(await run());
    } catch (e, s) {
      _log(op, e, s);
      return Err(Failure.fromException(e));
    }
  }

  Stream<Result<T>> _guardStream<T>(String op, Stream<T> source) =>
      source.transform(
        StreamTransformer<T, Result<T>>.fromHandlers(
          handleData: (data, sink) => sink.add(Ok(data)),
          handleError: (error, stack, sink) {
            _log(op, error, stack);
            sink.add(Err(firestoreFailure(error)));
          },
        ),
      );

  void _log(String op, Object error, StackTrace stack) => AppLogger.error(
    'Orders $op failed',
    error: error,
    stackTrace: stack,
    name: 'orders',
  );
}
