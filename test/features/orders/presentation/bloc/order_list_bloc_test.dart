import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/order.dart';
import 'package:merchant_tracker/features/orders/domain/order_page.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/domain/order_summary.dart';
import 'package:merchant_tracker/features/orders/presentation/bloc/order_list_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

typedef _Statuses = Result<Map<String, OrderStatus>>;

OrderSummary order(String id, OrderStatus status, {String name = 'Nimal'}) =>
    OrderSummary(
      id: id,
      status: status,
      customerName: name,
      destinationCity: 'Colombo',
      codCents: 150000,
      createdAt: DateTime.utc(2026, 12, 1),
    );

/// Full details of [id], as GET /v1/orders/{id} returns them.
Order detail(String id, OrderStatus status, {required DateTime createdAt}) =>
    Order(
      id: id,
      status: status,
      codCents: 99000,
      deliveryChargeCents: 35000,
      weightKg: 1.5,
      createdAt: createdAt,
      merchant: const OrderMerchant(
        name: 'Demo Store',
        code: 'MC-0002',
        pickupAddress: '1 Main St',
        originCity: 'Colombo',
        originWarehouse: 'Colombo',
      ),
      customer: const OrderCustomer(
        name: 'Ruwan Jayasuriya',
        city: 'Kandy',
        phone: '0771234567',
        destinationCity: 'Kandy',
        destinationWarehouse: 'Kandy',
      ),
    );

Future<void> tick() => Future<void>.delayed(Duration.zero);

OrderPage page(
  List<OrderSummary> items, {
  int page = 1,
  bool hasMore = false,
}) => OrderPage(
  items: items,
  page: page,
  limit: 20,
  total: items.length,
  hasMore: hasMore,
);

void main() {
  late _MockOrderRepository repo;

  const merchantId = 'MC-0002';
  final cf1 = order('CF0001', OrderStatus.confirmed, name: 'Nimal Perera');
  final cf2 = order('CF0002', OrderStatus.confirmed, name: 'Kasun Silva');
  final cf3 = order('CF0003', OrderStatus.confirmed, name: 'Amaya Fernando');

  setUp(() {
    repo = _MockOrderRepository();
  });

  void stubPage(Result<OrderPage> result, {OrderStatus? status, int page = 1}) {
    when(() => repo.getOrders(status: status, page: page, limit: 20))
        .thenAnswer((_) async => result);
  }

  OrderListBloc build() =>
      OrderListBloc(repo, searchDebounce: const Duration(milliseconds: 300));

  group('load', () {
    blocTest<OrderListBloc, OrderListState>(
      'shows the first page for the status',
      setUp: () => stubPage(
        Ok(page([cf1, cf2], hasMore: true)),
        status: OrderStatus.confirmed,
      ),
      build: build,
      act: (bloc) =>
          bloc.add(const OrderListStarted(status: OrderStatus.confirmed)),
      expect: () => [
        const OrderListLoading(filter: OrderStatus.confirmed),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1, cf2],
          page: 1,
          hasMore: true,
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.title, 'Confirmed');
        verifyNever(() => repo.watchStatuses(any()));
      },
    );

    blocTest<OrderListBloc, OrderListState>(
      'with no status asks for every order and titles it All Orders',
      setUp: () => stubPage(Ok(page([cf1]))),
      build: build,
      act: (bloc) => bloc.add(const OrderListStarted()),
      skip: 1,
      expect: () => [
        OrderListLoaded(items: [cf1], page: 1, hasMore: false),
      ],
      verify: (bloc) => expect(bloc.state.title, 'All Orders'),
    );

    blocTest<OrderListBloc, OrderListState>(
      'empty first page is Empty',
      setUp: () => stubPage(Ok(page([])), status: OrderStatus.delivered),
      build: build,
      act: (bloc) =>
          bloc.add(const OrderListStarted(status: OrderStatus.delivered)),
      expect: () => const [
        OrderListLoading(filter: OrderStatus.delivered),
        OrderListEmpty(filter: OrderStatus.delivered),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'failure shows the failure, and Refreshed retries through Loading',
      setUp: () => stubPage(const Err(ServerFailure())),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderListStarted());
        await Future<void>.delayed(Duration.zero);
        stubPage(Ok(page([cf1])));
        final done = Completer<void>();
        bloc.add(OrderListRefreshed(done: done));
        await done.future;
      },
      expect: () => [
        const OrderListLoading(),
        const OrderListFailure(ServerFailure()),
        const OrderListLoading(),
        OrderListLoaded(items: [cf1], page: 1, hasMore: false),
      ],
    );
  });

  group('next page', () {
    blocTest<OrderListBloc, OrderListState>(
      'appends page 2 and stops when hasMore is false',
      setUp: () {
        stubPage(Ok(page([cf1, cf2], hasMore: true)));
        stubPage(Ok(page([cf3], page: 2)), page: 2);
      },
      build: build,
      act: (bloc) async {
        bloc.add(const OrderListStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const OrderListNextPageRequested());
        await Future<void>.delayed(Duration.zero);
        // No more pages: ignored.
        bloc.add(const OrderListNextPageRequested());
      },
      skip: 1,
      expect: () => [
        OrderListLoaded(items: [cf1, cf2], page: 1, hasMore: true),
        OrderListLoaded(
          items: [cf1, cf2],
          page: 1,
          hasMore: true,
          loadingMore: true,
        ),
        OrderListLoaded(items: [cf1, cf2, cf3], page: 2, hasMore: false),
      ],
      verify: (_) =>
          verify(() => repo.getOrders(status: null, page: 2, limit: 20))
              .called(1),
    );

    blocTest<OrderListBloc, OrderListState>(
      'drops requests while a page is loading',
      setUp: () {
        stubPage(Ok(page([cf1], hasMore: true)));
        when(() => repo.getOrders(status: null, page: 2, limit: 20))
            .thenAnswer((_) async {
              await Future<void>.delayed(const Duration(milliseconds: 50));
              return Ok(page([cf2], page: 2, hasMore: true));
            });
      },
      build: build,
      act: (bloc) async {
        bloc.add(const OrderListStarted());
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const OrderListNextPageRequested())
          ..add(const OrderListNextPageRequested())
          ..add(const OrderListNextPageRequested());
        await Future<void>.delayed(const Duration(milliseconds: 100));
      },
      verify: (bloc) {
        verify(() => repo.getOrders(status: null, page: 2, limit: 20))
            .called(1);
        expect((bloc.state as OrderListLoaded).items, [cf1, cf2]);
      },
    );

    blocTest<OrderListBloc, OrderListState>(
      'a failed page keeps the rows and records the failure',
      setUp: () {
        stubPage(Ok(page([cf1], hasMore: true)));
        stubPage(const Err(NoConnectionFailure()), page: 2);
      },
      build: build,
      act: (bloc) async {
        bloc.add(const OrderListStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const OrderListNextPageRequested());
      },
      // Loading, page 1, loading more.
      skip: 3,
      expect: () => [
        OrderListLoaded(
          items: [cf1],
          page: 1,
          hasMore: true,
          loadMoreFailure: const NoConnectionFailure(),
        ),
      ],
    );
  });

  group('search', () {
    blocTest<OrderListBloc, OrderListState>(
      'waits 300 ms after the last keystroke and applies only that query',
      setUp: () => stubPage(Ok(page([cf1, cf2, cf3]))),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderListStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const OrderSearchChanged('k'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        bloc.add(const OrderSearchChanged('ka'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        bloc.add(const OrderSearchChanged(' KAS '));
        // Still inside the debounce window: nothing yet.
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect((bloc.state as OrderListLoaded).query, '');
      },
      wait: const Duration(milliseconds: 200),
      // Loading and the unfiltered page.
      skip: 2,
      expect: () => [
        OrderListLoaded(
          items: [cf1, cf2, cf3],
          page: 1,
          hasMore: false,
          query: 'KAS',
        ),
      ],
      verify: (bloc) =>
          expect((bloc.state as OrderListLoaded).visibleItems, [cf2]),
    );

    test('visibleItems matches order ID or customer name, any case', () {
      final state = OrderListLoaded(
        items: [cf1, cf2, cf3],
        page: 1,
        hasMore: false,
      );
      expect(state.copyWith(query: 'cf0003').visibleItems, [cf3]);
      expect(state.copyWith(query: 'PERERA').visibleItems, [cf1]);
      expect(state.copyWith(query: 'zzz').visibleItems, isEmpty);
      expect(state.visibleItems, [cf1, cf2, cf3]);
    });
  });

  group('live patch', () {
    late StreamController<_Statuses> statuses;

    setUp(() {
      statuses = StreamController<_Statuses>();
      when(() => repo.watchStatuses(merchantId))
          .thenAnswer((_) => statuses.stream);
      stubPage(
        Ok(page([cf1, cf2], hasMore: true)),
        status: OrderStatus.confirmed,
      );
    });

    // Not awaited: close() on a stream nobody listened to never completes.
    tearDown(() => unawaited(statuses.close()));

    blocTest<OrderListBloc, OrderListState>(
      'a later update changes the chip in place and keeps a row that left',
      build: build,
      act: (bloc) async {
        bloc.add(
          const OrderListStarted(
            status: OrderStatus.confirmed,
            merchantId: merchantId,
          ),
        );
        await tick();
        // The first snapshot after the load: nothing moved.
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.confirmed,
          }),
        );
        await tick();
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.pickupRiderAssigned,
          }),
        );
        await tick();
        // Same statuses again: no new state.
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.pickupRiderAssigned,
          }),
        );
      },
      skip: 2,
      expect: () => [
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1, cf2.withStatus(OrderStatus.pickupRiderAssigned)],
          page: 1,
          hasMore: true,
        ),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'drops rows from later pages whose live status left the filter',
      setUp: () => stubPage(
        Ok(page([cf3], page: 2)),
        status: OrderStatus.confirmed,
        page: 2,
      ),
      build: build,
      act: (bloc) async {
        bloc.add(
          const OrderListStarted(
            status: OrderStatus.confirmed,
            merchantId: merchantId,
          ),
        );
        await tick();
        statuses.add(const Ok({'CF0003': OrderStatus.cancelled}));
        await tick();
        bloc.add(const OrderListNextPageRequested());
      },
      verify: (bloc) =>
          expect((bloc.state as OrderListLoaded).items, [cf1, cf2]),
    );

    blocTest<OrderListBloc, OrderListState>(
      'a failing live stream leaves the list alone',
      build: build,
      act: (bloc) async {
        bloc.add(
          const OrderListStarted(
            status: OrderStatus.confirmed,
            merchantId: merchantId,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        statuses.add(const Err(NoConnectionFailure()));
      },
      skip: 1,
      expect: () => [
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1, cf2],
          page: 1,
          hasMore: true,
        ),
      ],
    );
  });

  group('reconcile with live statuses', () {
    late StreamController<_Statuses> statuses;

    // Orders the mock's confirmed list does not return.
    final cf9 = detail(
      'CF0009',
      OrderStatus.inTransit,
      createdAt: DateTime.utc(2026, 12, 9),
    );
    final cf8 = detail(
      'CF0008',
      OrderStatus.draft,
      createdAt: DateTime.utc(2026, 12, 8),
    );
    final row9 = cf9.toSummary().withStatus(OrderStatus.confirmed);
    final row8 = cf8.toSummary().withStatus(OrderStatus.confirmed);

    setUp(() {
      statuses = StreamController<_Statuses>();
      when(() => repo.watchStatuses(merchantId))
          .thenAnswer((_) => statuses.stream);
      when(() => repo.getOrder('CF0009')).thenAnswer((_) async => Ok(cf9));
      when(() => repo.getOrder('CF0008')).thenAnswer((_) async => Ok(cf8));
    });

    tearDown(() => unawaited(statuses.close()));

    void start(
      OrderListBloc bloc, {
      OrderStatus? status = OrderStatus.confirmed,
    }) => bloc.add(OrderListStarted(status: status, merchantId: merchantId));

    /// Holds page 1 until the returned completer completes.
    Completer<Result<OrderPage>> holdFirstPage() {
      final completer = Completer<Result<OrderPage>>();
      when(
        () => repo.getOrders(status: OrderStatus.confirmed, page: 1, limit: 20),
      ).thenAnswer((_) => completer.future);
      return completer;
    }

    blocTest<OrderListBloc, OrderListState>(
      'an order moved into the filter is fetched by ID and added at the top',
      setUp: () =>
          stubPage(Ok(page([cf1, cf2])), status: OrderStatus.confirmed),
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.confirmed,
            'CF0009': OrderStatus.confirmed,
          }),
        );
        await tick();
      },
      skip: 2,
      expect: () => [
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9, cf1, cf2],
          page: 1,
          hasMore: false,
        ),
      ],
      verify: (_) {
        verify(() => repo.getOrder('CF0009')).called(1);
        expect(row9.customerName, 'Ruwan Jayasuriya');
        expect(row9.destinationCity, 'Kandy');
      },
    );

    blocTest<OrderListBloc, OrderListState>(
      'on load, a row whose live status moved out of the filter is removed',
      build: build,
      act: (bloc) async {
        final firstPage = holdFirstPage();
        start(bloc);
        await tick();
        // The live statuses arrive before the REST page.
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.delivered,
          }),
        );
        await tick();
        firstPage.complete(Ok(page([cf1, cf2])));
      },
      expect: () => [
        const OrderListLoading(filter: OrderStatus.confirmed),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1],
          page: 1,
          hasMore: false,
        ),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'the first snapshot after the REST page reconciles fully',
      setUp: () =>
          stubPage(Ok(page([cf1, cf2])), status: OrderStatus.confirmed),
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.delivered,
            'CF0009': OrderStatus.confirmed,
          }),
        );
        await tick();
      },
      expect: () => [
        const OrderListLoading(filter: OrderStatus.confirmed),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1, cf2],
          page: 1,
          hasMore: false,
        ),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1],
          page: 1,
          hasMore: false,
        ),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9, cf1],
          page: 1,
          hasMore: false,
        ),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'a later update keeps visible rows but adds new matches at the top',
      setUp: () =>
          stubPage(Ok(page([cf1, cf2])), status: OrderStatus.confirmed),
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.confirmed,
          }),
        );
        await tick();
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.pickupRiderAssigned,
            'CF0009': OrderStatus.confirmed,
          }),
        );
        await tick();
      },
      skip: 2,
      expect: () => [
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1, cf2.withStatus(OrderStatus.pickupRiderAssigned)],
          page: 1,
          hasMore: false,
        ),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9, cf1, cf2.withStatus(OrderStatus.pickupRiderAssigned)],
          page: 1,
          hasMore: false,
        ),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'mock page empty but a live match exists: Loaded, not Empty',
      build: build,
      act: (bloc) async {
        final firstPage = holdFirstPage();
        start(bloc);
        await tick();
        statuses.add(const Ok({'CF0009': OrderStatus.confirmed}));
        await tick();
        firstPage.complete(Ok(page([])));
      },
      expect: () => [
        const OrderListLoading(filter: OrderStatus.confirmed),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9],
          page: 1,
          hasMore: false,
        ),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'Empty turns into Loaded when a live match arrives after the page',
      setUp: () => stubPage(Ok(page([])), status: OrderStatus.confirmed),
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        statuses.add(const Ok({'CF0009': OrderStatus.confirmed}));
        await tick();
      },
      expect: () => [
        const OrderListLoading(filter: OrderStatus.confirmed),
        const OrderListEmpty(filter: OrderStatus.confirmed),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9],
          page: 1,
          hasMore: false,
        ),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'a failed fetch skips that order and still shows the others',
      setUp: () {
        stubPage(Ok(page([cf1])), status: OrderStatus.confirmed);
        when(() => repo.getOrder('CF0008'))
            .thenAnswer((_) async => const Err(NotFoundFailure()));
      },
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0008': OrderStatus.confirmed,
            'CF0009': OrderStatus.confirmed,
          }),
        );
        await tick();
      },
      skip: 2,
      expect: () => [
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9, cf1],
          page: 1,
          hasMore: false,
        ),
      ],
      verify: (_) {
        verify(() => repo.getOrder('CF0008')).called(1);
        verify(() => repo.getOrder('CF0009')).called(1);
      },
    );

    blocTest<OrderListBloc, OrderListState>(
      'several additions are fetched together, newest first',
      setUp: () => stubPage(Ok(page([cf1])), status: OrderStatus.confirmed),
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        statuses.add(
          const Ok({
            'CF0008': OrderStatus.confirmed,
            'CF0009': OrderStatus.confirmed,
          }),
        );
        await tick();
      },
      skip: 2,
      expect: () => [
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9, row8, cf1],
          page: 1,
          hasMore: false,
        ),
      ],
    );

    blocTest<OrderListBloc, OrderListState>(
      'more pages remain: no additions until the last page has loaded',
      setUp: () {
        stubPage(Ok(page([cf1], hasMore: true)), status: OrderStatus.confirmed);
        stubPage(
          Ok(page([cf2], page: 2)),
          status: OrderStatus.confirmed,
          page: 2,
        );
      },
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        // CF0002 is on page 2: once that loads it must not be added twice.
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.confirmed,
            'CF0009': OrderStatus.confirmed,
          }),
        );
        await tick();
        verifyNever(() => repo.getOrder(any()));
        bloc.add(const OrderListNextPageRequested());
        await tick();
      },
      skip: 2,
      expect: () => [
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1],
          page: 1,
          hasMore: true,
          loadingMore: true,
        ),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [cf1, cf2],
          page: 2,
          hasMore: false,
        ),
        OrderListLoaded(
          filter: OrderStatus.confirmed,
          items: [row9, cf1, cf2],
          page: 2,
          hasMore: false,
        ),
      ],
      verify: (_) {
        verify(() => repo.getOrder('CF0009')).called(1);
        verifyNever(() => repo.getOrder('CF0002'));
      },
    );

    blocTest<OrderListBloc, OrderListState>(
      'All orders: no reconcile',
      setUp: () => stubPage(Ok(page([cf1, cf2]))),
      build: build,
      act: (bloc) async {
        start(bloc, status: null);
        await tick();
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.delivered,
            'CF0009': OrderStatus.confirmed,
          }),
        );
        await tick();
      },
      skip: 2,
      expect: () => [
        OrderListLoaded(
          items: [cf1, cf2.withStatus(OrderStatus.delivered)],
          page: 1,
          hasMore: false,
        ),
      ],
      verify: (_) => verifyNever(() => repo.getOrder(any())),
    );

    blocTest<OrderListBloc, OrderListState>(
      'added rows take part in search',
      setUp: () =>
          stubPage(Ok(page([cf1, cf2])), status: OrderStatus.confirmed),
      build: build,
      act: (bloc) async {
        start(bloc);
        await tick();
        statuses.add(const Ok({'CF0009': OrderStatus.confirmed}));
        await tick();
        bloc.add(const OrderSearchChanged('ruwan'));
        await Future<void>.delayed(const Duration(milliseconds: 350));
      },
      verify: (bloc) =>
          expect((bloc.state as OrderListLoaded).visibleItems, [row9]),
    );
  });
}
