import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/order_counts.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_summary_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

typedef _Statuses = Result<Map<String, OrderStatus>>;

void main() {
  late _MockOrderRepository repo;
  late StreamController<_Statuses> statuses;

  const merchantId = 'MC-0002';
  const first = {
    'CF1': OrderStatus.draft,
    'CF2': OrderStatus.draft,
    'CF3': OrderStatus.outForDelivery,
  };
  // CF3 is delivered: out for delivery drops to 0, delivered goes to 1.
  const afterDelivery = {
    'CF1': OrderStatus.draft,
    'CF2': OrderStatus.draft,
    'CF3': OrderStatus.delivered,
  };

  setUp(() {
    repo = _MockOrderRepository();
    statuses = StreamController<_Statuses>();
    when(() => repo.watchStatuses(merchantId))
        .thenAnswer((_) => statuses.stream);
  });

  // Not awaited: close() on a stream nobody listened to never completes.
  tearDown(() => unawaited(statuses.close()));

  OrderSummaryCubit build() => OrderSummaryCubit(repo);

  blocTest<OrderSummaryCubit, OrderSummaryState>(
    'counts come from the status stream',
    build: build,
    act: (cubit) async {
      await cubit.watch(merchantId);
      statuses.add(const Ok(first));
    },
    expect: () => [
      const OrderSummaryLoading(),
      OrderSummaryLoaded(OrderCounts.fromStatuses(first)),
    ],
    verify: (cubit) {
      final counts = (cubit.state as OrderSummaryLoaded).counts;
      expect(counts.total, 3);
      expect(counts.of(OrderStatus.draft), 2);
      expect(counts.of(OrderStatus.outForDelivery), 1);
      expect(counts.of(OrderStatus.cancelled), 0);
    },
  );

  blocTest<OrderSummaryCubit, OrderSummaryState>(
    'a count changes the moment a status changes',
    build: build,
    act: (cubit) async {
      await cubit.watch(merchantId);
      statuses
        ..add(const Ok(first))
        ..add(const Ok(afterDelivery));
    },
    expect: () => [
      const OrderSummaryLoading(),
      OrderSummaryLoaded(OrderCounts.fromStatuses(first)),
      OrderSummaryLoaded(OrderCounts.fromStatuses(afterDelivery)),
    ],
    verify: (cubit) {
      final counts = (cubit.state as OrderSummaryLoaded).counts;
      expect(counts.of(OrderStatus.delivered), 1);
      expect(counts.of(OrderStatus.outForDelivery), 0);
      expect(counts.total, 3);
    },
  );

  blocTest<OrderSummaryCubit, OrderSummaryState>(
    'permission denied: Loading then Failure',
    build: build,
    act: (cubit) async {
      await cubit.watch(merchantId);
      statuses.add(const Err(ForbiddenFailure()));
    },
    expect: () => [
      const OrderSummaryLoading(),
      const OrderSummaryFailure(ForbiddenFailure()),
    ],
  );

  blocTest<OrderSummaryCubit, OrderSummaryState>(
    'retry listens again and recovers',
    setUp: () {
      final second = StreamController<_Statuses>();
      var calls = 0;
      when(() => repo.watchStatuses(merchantId)).thenAnswer((_) {
        calls++;
        if (calls == 1) {
          return Stream.value(const Err(NoConnectionFailure()));
        }
        scheduleMicrotask(() => second.add(const Ok(first)));
        return second.stream;
      });
    },
    build: build,
    act: (cubit) async {
      await cubit.watch(merchantId);
      await Future<void>.delayed(Duration.zero);
      await cubit.retry();
    },
    expect: () => [
      const OrderSummaryLoading(),
      const OrderSummaryFailure(NoConnectionFailure()),
      const OrderSummaryLoading(),
      OrderSummaryLoaded(OrderCounts.fromStatuses(first)),
    ],
    verify: (_) => verify(() => repo.watchStatuses(merchantId)).called(2),
  );

  blocTest<OrderSummaryCubit, OrderSummaryState>(
    'no orders is Empty, and the first order still shows up',
    build: build,
    act: (cubit) async {
      await cubit.watch(merchantId);
      statuses
        ..add(const Ok({}))
        ..add(const Ok({'CF1': OrderStatus.draft}));
    },
    expect: () => [
      const OrderSummaryLoading(),
      const OrderSummaryEmpty(),
      OrderSummaryLoaded(
        OrderCounts.fromStatuses(const {'CF1': OrderStatus.draft}),
      ),
    ],
  );

  blocTest<OrderSummaryCubit, OrderSummaryState>(
    'nothing arrives in time (offline, empty cache): the offline error',
    build: () => OrderSummaryCubit(
      repo,
      firstResultTimeout: const Duration(milliseconds: 20),
    ),
    act: (cubit) => cubit.watch(merchantId),
    wait: const Duration(milliseconds: 60),
    expect: () => [
      const OrderSummaryLoading(),
      const OrderSummaryFailure(NoConnectionFailure()),
    ],
    verify: (_) => expect(statuses.hasListener, isFalse),
  );

  blocTest<OrderSummaryCubit, OrderSummaryState>(
    'a result in time cancels the offline timeout',
    build: () => OrderSummaryCubit(
      repo,
      firstResultTimeout: const Duration(milliseconds: 20),
    ),
    act: (cubit) async {
      await cubit.watch(merchantId);
      statuses.add(const Ok(first));
    },
    wait: const Duration(milliseconds: 60),
    expect: () => [
      const OrderSummaryLoading(),
      OrderSummaryLoaded(OrderCounts.fromStatuses(first)),
    ],
  );

  test('closing the cubit stops listening', () async {
    final cubit = build();
    await cubit.watch(merchantId);
    expect(statuses.hasListener, isTrue);

    await cubit.close();

    expect(statuses.hasListener, isFalse);
  });
}
