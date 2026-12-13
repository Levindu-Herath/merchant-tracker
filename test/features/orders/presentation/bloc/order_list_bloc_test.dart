import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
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
      'changes the chip in place and keeps a row that left the filter',
      build: build,
      act: (bloc) async {
        bloc.add(
          const OrderListStarted(
            status: OrderStatus.confirmed,
            merchantId: merchantId,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        statuses.add(
          const Ok({
            'CF0001': OrderStatus.confirmed,
            'CF0002': OrderStatus.pickupRiderAssigned,
          }),
        );
        await Future<void>.delayed(Duration.zero);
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
      'applies known live statuses to rows from later pages',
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
        await Future<void>.delayed(Duration.zero);
        statuses.add(const Ok({'CF0003': OrderStatus.cancelled}));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const OrderListNextPageRequested());
      },
      verify: (bloc) => expect(
        (bloc.state as OrderListLoaded).items.last.status,
        OrderStatus.cancelled,
      ),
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
}
