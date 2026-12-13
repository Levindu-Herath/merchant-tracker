import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/network/error_interceptor.dart';
import 'package:merchant_tracker/features/orders/data/order_remote_data_source.dart';

import '../../../fixtures/fixture.dart';
import '../../../helpers/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;

  DioOrderRemoteDataSource source(Map<String, FakeReply> routes) {
    adapter = FakeHttpAdapter(routes);
    final dio = Dio(BaseOptions(baseUrl: 'https://mock.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(ErrorInterceptor());
    return DioOrderRemoteDataSource(dio);
  }

  FakeReply file(String name, {int status = 200}) =>
      FakeHttpAdapter.json(fixture('orders/$name'), status: status);

  group('orders list', () {
    test('sends status, page and limit and reads data and meta', () async {
      final page = await source({'/v1/orders': file('list_all_page3.json')})
          .fetchOrders(status: 'all', page: 3, limit: 20);

      expect(adapter.requestedUris.single.queryParameters, {
        'status': 'all',
        'page': '3',
        'limit': '20',
      });
      expect(page.items, isNotEmpty);
      expect(page.meta.page, 3);
      expect(page.meta.hasMore, isFalse);
    });

    test('401 example becomes Unauthorized', () async {
      await expectLater(
        source({'/v1/orders': file('list_401.json', status: 401)})
            .fetchOrders(status: 'all', page: 1, limit: 20),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('500 example becomes a server error', () async {
      await expectLater(
        source({'/v1/orders': file('list_500.json', status: 500)})
            .fetchOrders(status: 'all', page: 1, limit: 20),
        throwsA(isA<ServerException>()),
      );
    });

    test('a page without meta is a bad response', () async {
      await expectLater(
        source({'/v1/orders': file('list_no_meta.json')})
            .fetchOrders(status: 'all', page: 1, limit: 20),
        throwsA(isA<BadResponseException>()),
      );
    });
  });

  group('order details', () {
    test('reads one order', () async {
      final order = await source({
        '/v1/orders/CF0003086': file('details_CF0003086.json'),
      }).fetchOrder('CF0003086');

      expect(order.id, 'CF0003086');
      expect(order.customer.name, isNotEmpty);
    });

    test('404 example becomes NotFound with the API code', () async {
      await expectLater(
        source({'/v1/orders/CF0009999': file('details_404.json', status: 404)})
            .fetchOrder('CF0009999'),
        throwsA(
          isA<NotFoundException>().having(
            (e) => e.code,
            'code',
            'ORDER_NOT_FOUND',
          ),
        ),
      );
    });

    test('bad JSON is a bad response', () async {
      for (final name in [
        'details_truncated.json',
        'details_missing_customer.json',
      ]) {
        await expectLater(
          source({'/v1/orders/CF0003068': file(name)}).fetchOrder('CF0003068'),
          throwsA(isA<BadResponseException>()),
          reason: name,
        );
      }
    });

    test('the order ID is encoded in the path', () async {
      await expectLater(
        source({}).fetchOrder('CF/../dashboard'),
        throwsA(isA<NotFoundException>()),
      );
      expect(adapter.requested.single, '/v1/orders/CF%2F..%2Fdashboard');
    });
  });

  test('history and invoices read their lists', () async {
    final ds = source({
      '/v1/orders/CF0003086/history': file('history_CF0003086.json'),
      '/v1/orders/CF0003086/invoices': file('invoices_CF0003086.json'),
    });

    expect(await ds.fetchHistory('CF0003086'), hasLength(9));
    expect(await ds.fetchInvoices('CF0003086'), hasLength(4));
  });

  test('a history item of the wrong shape is a bad response', () async {
    await expectLater(
      source({
        '/v1/orders/CF0003086/history': FakeHttpAdapter.json(
          '{"data": [{"status": "draft"}]}',
        ),
      }).fetchHistory('CF0003086'),
      throwsA(isA<BadResponseException>()),
    );
  });
}
