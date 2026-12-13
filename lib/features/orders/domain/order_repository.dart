import '../../../core/error/result.dart';
import 'invoice.dart';
import 'order.dart';
import 'order_event.dart';
import 'order_page.dart';
import 'order_status.dart';

/// Orders from the REST mock plus live status from Firestore. Never throws:
/// futures complete with a [Result] and streams emit one.
abstract interface class OrderRepository {
  /// One page of orders. [status] null means every status.
  Future<Result<OrderPage>> getOrders({
    OrderStatus? status,
    int page = 1,
    int limit = 20,
  });

  /// Full details of order [id]. A missing order is `NotFoundFailure`.
  Future<Result<Order>> getOrder(String id);

  /// History of order [id], newest first.
  Future<Result<List<OrderEvent>>> getHistory(String id);

  /// Invoice steps of order [id], newest first.
  Future<Result<List<Invoice>>> getInvoices(String id);

  /// Live status of every order of [merchantId], keyed by order ID.
  ///
  /// Emits a new map whenever any status changes. An error is emitted as
  /// an [Err]; the stream then ends.
  Stream<Result<Map<String, OrderStatus>>> watchStatuses(String merchantId);

  /// Live status-change events of order [id], newest first.
  Stream<Result<List<OrderEvent>>> watchEvents(String id);
}
