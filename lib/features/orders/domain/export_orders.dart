import '../../../core/error/result.dart';
import 'order.dart';
import 'order_repository.dart';
import 'order_status.dart';

/// Reports progress: [done] of [total] orders fetched.
typedef ExportProgress = void Function(int done, int total);

/// Every order with [status] (null for all), with full details, in list
/// order, for the Excel export.
///
/// The list endpoint has no phone, weight or delivery charge, so each
/// order's details are fetched too, [concurrency] at a time to go easy on
/// the API. Any failed request fails the whole export: a sheet with
/// missing rows would look complete when it is not.
Future<Result<List<Order>>> fetchOrdersForExport(
  OrderRepository repository, {
  OrderStatus? status,
  int pageSize = 50,
  int concurrency = 4,
  int maxPages = 100,
  ExportProgress? onProgress,
}) async {
  final ids = <String>[];
  final seen = <String>{};
  for (var page = 1; page <= maxPages; page++) {
    final result = await repository.getOrders(
      status: status,
      page: page,
      limit: pageSize,
    );
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final orderPage):
        for (final summary in orderPage.items) {
          if (seen.add(summary.id)) ids.add(summary.id);
        }
        if (!orderPage.hasMore || orderPage.items.isEmpty) {
          return _details(repository, ids, concurrency, onProgress);
        }
    }
  }
  // A server that never stops saying hasMore: export what was listed.
  return _details(repository, ids, concurrency, onProgress);
}

Future<Result<List<Order>>> _details(
  OrderRepository repository,
  List<String> ids,
  int concurrency,
  ExportProgress? onProgress,
) async {
  final orders = List<Order?>.filled(ids.length, null);
  var done = 0;
  onProgress?.call(0, ids.length);
  for (var start = 0; start < ids.length; start += concurrency) {
    final end = (start + concurrency).clamp(0, ids.length);
    final batch = await Future.wait([
      for (var i = start; i < end; i++) repository.getOrder(ids[i]),
    ]);
    for (var j = 0; j < batch.length; j++) {
      switch (batch[j]) {
        case Ok(value: final order):
          orders[start + j] = order;
        case Err(:final failure):
          return Err(failure);
      }
    }
    done += batch.length;
    onProgress?.call(done, ids.length);
  }
  return Ok([for (final order in orders) order!]);
}
