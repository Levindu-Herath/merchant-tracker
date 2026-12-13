import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/core/network/error_interceptor.dart';
import 'package:merchant_tracker/features/orders/data/order_dtos.dart';
import 'package:merchant_tracker/features/orders/data/order_live_data_source.dart';
import 'package:merchant_tracker/features/orders/data/order_remote_data_source.dart';
import 'package:merchant_tracker/features/orders/data/order_repository_impl.dart';
import 'package:merchant_tracker/features/orders/domain/order_event.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/fixture.dart';
import '../../../helpers/fake_http_adapter.dart';

class _MockRemote extends Mock implements OrderRemoteDataSource {}

class _MockLive extends Mock implements OrderLiveDataSource {}

/// Matches an [Err] carrying [failure], whatever its type argument.
Matcher _isErr(Failure failure) =>
    isA<Err<dynamic>>().having((e) => e.failure, 'failure', failure);

T _ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw TestFailure('Expected Ok, got $failure'),
};

OrderEventDto _event(String status, DateTime at) => OrderEventDto(
  status: status,
  actorName: 'Hub Operator',
  actorRole: 'Warehouse Staff',
  createdAt: at,
);

void main() {
  late _MockRemote remote;
  late _MockLive live;
  late OrderRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    live = _MockLive();
    repo = OrderRepositoryImpl(remote: remote, live: live);
  });

  group('getOrders', () {
    setUp(() {
      when(
        () => remote.fetchOrders(
          status: any(named: 'status'),
          page: any(named: 'page'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer(
        (_) async => const OrderPageDto(
          items: [],
          meta: PageMetaDto(page: 2, limit: 10, total: 0, hasMore: false),
        ),
      );
    });

    test('no status asks for all', () async {
      await repo.getOrders();

      verify(() => remote.fetchOrders(status: 'all', page: 1, limit: 20));
    });

    test('a status sends its API code', () async {
      final page = _ok(
        await repo.getOrders(
          status: OrderStatus.outForDelivery,
          page: 2,
          limit: 10,
        ),
      );

      verify(
        () =>
            remote.fetchOrders(status: 'out_for_delivery', page: 2, limit: 10),
      );
      expect(page.page, 2);
    });
  });

  test('details 404 from the mock is NotFoundFailure', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://mock.test'))
      ..httpClientAdapter = FakeHttpAdapter({
        '/v1/orders/CF0009999': FakeHttpAdapter.json(
          fixture('orders/details_404.json'),
          status: 404,
        ),
      })
      ..interceptors.add(ErrorInterceptor());
    final real = OrderRepositoryImpl(
      remote: DioOrderRemoteDataSource(dio),
      live: live,
    );

    final result = await real.getOrder('CF0009999');

    expect(result, _isErr(const NotFoundFailure()));
    expect((result as Err).failure.message, 'This order could not be found.');
  });

  test('details with an unknown status still load', () async {
    when(() => remote.fetchOrder('CF0003068')).thenAnswer(
      (_) async => OrderDto.fromJson(
        fixtureJson('orders/details_unknown_status.json')['data']
            as Map<String, dynamic>,
      ),
    );

    final order = _ok(await repo.getOrder('CF0003068'));

    expect(order.status, OrderStatus.unknown);
  });

  test('history comes back newest first even if the API mixes it', () async {
    final day = DateTime.utc(2026, 12, 1);
    when(() => remote.fetchHistory('CF1')).thenAnswer(
      (_) async => [
        _event('confirmed', day.add(const Duration(hours: 1))),
        _event('in_transit', day.add(const Duration(hours: 5))),
        _event('draft', day),
      ],
    );

    final events = _ok(await repo.getHistory('CF1'));

    expect(events.map((e) => e.status), [
      OrderStatus.inTransit,
      OrderStatus.confirmed,
      OrderStatus.draft,
    ]);
  });

  test('invoices map in cents, newest first', () async {
    when(() => remote.fetchInvoices('CF0003086')).thenAnswer(
      (_) async => [
        for (final item
            in (fixtureJson('orders/invoices_CF0003086.json')['data'] as List)
                .reversed)
          InvoiceDto.fromJson(item as Map<String, dynamic>),
      ],
    );

    final invoices = _ok(await repo.getInvoices('CF0003086'));

    expect(invoices.first.createdAt.isAfter(invoices.last.createdAt), isTrue);
    expect(invoices.every((i) => i.amountCents == 9653000), isTrue);
  });

  group('errors become failures', () {
    final cases = <Object, Failure>{
      const NoConnectionException(): const NoConnectionFailure(),
      const RequestTimeoutException(): const TimeoutFailure(),
      const UnauthorizedException(): const SessionExpiredFailure(),
      const NotFoundException(): const NotFoundFailure(),
      const ServerException(): const ServerFailure(),
      const BadResponseException(): const ServerFailure(),
      StateError('surprise'): const UnexpectedFailure(),
    };
    cases.forEach((error, failure) {
      test('${error.runtimeType} -> ${failure.runtimeType}', () async {
        when(
          () => remote.fetchOrders(
            status: any(named: 'status'),
            page: any(named: 'page'),
            limit: any(named: 'limit'),
          ),
        ).thenThrow(error);
        when(() => remote.fetchOrder(any())).thenThrow(error);
        when(() => remote.fetchHistory(any())).thenThrow(error);
        when(() => remote.fetchInvoices(any())).thenThrow(error);

        expect(await repo.getOrders(), _isErr(failure));
        expect(await repo.getOrder('CF1'), _isErr(failure));
        expect(await repo.getHistory('CF1'), _isErr(failure));
        expect(await repo.getInvoices('CF1'), _isErr(failure));
      });
    });
  });

  group('live streams', () {
    test('statuses arrive wrapped in Ok', () async {
      when(() => live.watchStatuses('MC-0002'))
          .thenAnswer((_) => Stream.value({'CF1': OrderStatus.delivered}));

      final first = await repo.watchStatuses('MC-0002').first;

      expect(_ok(first), {'CF1': OrderStatus.delivered});
    });

    test('a refused query becomes ForbiddenFailure', () async {
      when(() => live.watchStatuses(any())).thenAnswer(
        (_) => Stream.error(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        ),
      );

      expect(
        await repo.watchStatuses('MC-0009').first,
        _isErr(const ForbiddenFailure()),
      );
    });

    test('events keep flowing, and an outage becomes NoConnection', () async {
      final controller = StreamController<List<OrderEvent>>();
      when(() => live.watchEvents('CF1')).thenAnswer((_) => controller.stream);
      final event = OrderEvent(
        status: OrderStatus.delivered,
        note: '',
        actorName: 'Rider',
        actorRole: 'Rider',
        createdAt: DateTime.utc(2026, 12, 13),
      );

      final results = repo.watchEvents('CF1');
      final expectation = expectLater(
        results,
        emitsInOrder([
          isA<Ok<List<OrderEvent>>>(),
          _isErr(const NoConnectionFailure()),
          emitsDone,
        ]),
      );
      controller
        ..add([event])
        ..addError(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        );
      await controller.close();
      await expectation;
    });
  });
}
