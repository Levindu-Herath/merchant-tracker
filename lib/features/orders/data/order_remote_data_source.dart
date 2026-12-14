import 'package:dio/dio.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/api_reader.dart';
import 'order_dtos.dart';

/// Reads the orders endpoints of the REST mock.
///
/// Throws only [AppException]s: a 404 becomes [NotFoundException], and a
/// body that does not match the contract becomes [BadResponseException].
abstract interface class OrderRemoteDataSource {
  /// `GET /v1/orders?status=&page=&limit=`. [status] is an API code or
  /// `all`.
  Future<OrderPageDto> fetchOrders({
    required String status,
    required int page,
    required int limit,
  });

  /// `GET /v1/orders/{id}`.
  Future<OrderDto> fetchOrder(String id);

  /// `GET /v1/orders/{id}/history`.
  Future<List<OrderEventDto>> fetchHistory(String id);

  /// `GET /v1/orders/{id}/invoices`.
  Future<List<InvoiceDto>> fetchInvoices(String id);
}

/// [OrderRemoteDataSource] over the app's [Dio].
class DioOrderRemoteDataSource implements OrderRemoteDataSource {
  /// Creates the data source.
  DioOrderRemoteDataSource(Dio dio) : _api = ApiReader(dio);

  final ApiReader _api;

  /// Path of the orders list.
  static const ordersPath = ApiPaths.orders;

  /// Path of one order.
  static String orderPath(String id) => ApiPaths.order(id);

  @override
  Future<OrderPageDto> fetchOrders({
    required String status,
    required int page,
    required int limit,
  }) async {
    final body = await _api.get(
      ordersPath,
      query: {'status': status, 'page': page, 'limit': limit},
    );
    return ApiReader.parse(
      ordersPath,
      () => OrderPageDto(
        items: [
          for (final item in ApiReader.objects(body['data']))
            OrderSummaryDto.fromJson(item),
        ],
        meta: PageMetaDto.fromJson(ApiReader.object(body['meta'])),
      ),
    );
  }

  @override
  Future<OrderDto> fetchOrder(String id) async {
    final path = orderPath(id);
    final body = await _api.get(path);
    return ApiReader.parse(
      path,
      () => OrderDto.fromJson(ApiReader.object(body['data'])),
    );
  }

  @override
  Future<List<OrderEventDto>> fetchHistory(String id) async {
    final path = '${orderPath(id)}/history';
    final body = await _api.get(path);
    return ApiReader.parse(
      path,
      () => [
        for (final item in ApiReader.objects(body['data']))
          OrderEventDto.fromJson(item),
      ],
    );
  }

  @override
  Future<List<InvoiceDto>> fetchInvoices(String id) async {
    final path = '${orderPath(id)}/invoices';
    final body = await _api.get(path);
    return ApiReader.parse(
      path,
      () => [
        for (final item in ApiReader.objects(body['data']))
          InvoiceDto.fromJson(item),
      ],
    );
  }
}
