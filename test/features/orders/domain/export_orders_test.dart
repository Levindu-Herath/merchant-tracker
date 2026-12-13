import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/export_orders.dart';
import 'package:merchant_tracker/features/orders/domain/export_record.dart';
import 'package:merchant_tracker/features/orders/domain/order.dart';
import 'package:merchant_tracker/features/orders/domain/order_page.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/domain/order_summary.dart';
import 'package:mocktail/mocktail.dart';

import '../order_fixtures.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

OrderSummary _summary(String id) => OrderSummary(
  id: id,
  status: OrderStatus.delivered,
  customerName: 'Nimal',
  destinationCity: 'Colombo',
  codCents: 100,
  createdAt: DateTime.utc(2026, 12),
);

Order _order(String id) => Order(
  id: id,
  status: OrderStatus.delivered,
  codCents: testOrder.codCents,
  deliveryChargeCents: testOrder.deliveryChargeCents,
  weightKg: testOrder.weightKg,
  createdAt: testOrder.createdAt,
  merchant: testOrder.merchant,
  customer: testOrder.customer,
);

void main() {
  late _MockOrderRepository repo;

  setUp(() {
    repo = _MockOrderRepository();
    when(() => repo.getOrder(any())).thenAnswer(
      (i) async => Ok(_order(i.positionalArguments.first as String)),
    );
  });

  void page(int n, List<String> ids, {required bool hasMore}) =>
      when(
        () => repo.getOrders(status: OrderStatus.delivered, page: n, limit: 50),
      ).thenAnswer(
        (_) async => Ok(
          OrderPage(
            items: [for (final id in ids) _summary(id)],
            page: n,
            limit: 50,
            total: 5,
            hasMore: hasMore,
          ),
        ),
      );

  test(
    'reads every page, then the details of each order, in list order',
    () async {
      page(1, ['A', 'B', 'C'], hasMore: true);
      page(2, ['D', 'E'], hasMore: false);
      final progress = <(int, int)>[];

      final result = await fetchOrdersForExport(
        repo,
        status: OrderStatus.delivered,
        concurrency: 2,
        onProgress: (done, total) => progress.add((done, total)),
      );

      expect((result as Ok<List<Order>>).value.map((o) => o.id), [
        'A',
        'B',
        'C',
        'D',
        'E',
      ]);
      expect(progress, [(0, 5), (2, 5), (4, 5), (5, 5)]);
      verify(() => repo.getOrder(any())).called(5);
    },
  );

  test('an order on two pages is exported once', () async {
    page(1, ['A', 'B'], hasMore: true);
    page(2, ['B', 'C'], hasMore: false);
    final result = await fetchOrdersForExport(
      repo,
      status: OrderStatus.delivered,
    );
    expect((result as Ok<List<Order>>).value.map((o) => o.id), ['A', 'B', 'C']);
  });

  test('no orders is an empty list', () async {
    page(1, [], hasMore: false);
    final result = await fetchOrdersForExport(
      repo,
      status: OrderStatus.delivered,
    );
    expect((result as Ok<List<Order>>).value, isEmpty);
  });

  test('a failed page fails the export', () async {
    page(1, ['A'], hasMore: true);
    when(
      () => repo.getOrders(status: OrderStatus.delivered, page: 2, limit: 50),
    ).thenAnswer((_) async => const Err(NoConnectionFailure()));
    final result = await fetchOrdersForExport(
      repo,
      status: OrderStatus.delivered,
    );
    expect((result as Err).failure, isA<NoConnectionFailure>());
  });

  test('a failed detail fails the export rather than leave a gap', () async {
    page(1, ['A', 'B'], hasMore: false);
    when(() => repo.getOrder('B'))
        .thenAnswer((_) async => const Err(ServerFailure()));
    final result = await fetchOrdersForExport(
      repo,
      status: OrderStatus.delivered,
    );
    expect((result as Err).failure, isA<ServerFailure>());
  });

  test('file name: status and Colombo time stamp', () {
    // 13:15 UTC is 18:45 in Colombo.
    final now = DateTime.utc(2026, 12, 13, 13, 15);
    expect(
      exportFileName(OrderStatus.delivered, now),
      'orders_delivered_20261213_1845.xlsx',
    );
    expect(exportFileName(null, now), 'orders_all_20261213_1845.xlsx');
  });
}
