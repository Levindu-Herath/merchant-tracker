import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../order_fixtures.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

typedef _Statuses = Result<Map<String, OrderStatus>>;

const _id = testOrderId;
const _merchantId = testMerchantId;

void main() {
  late _MockOrderRepository repo;
  late StreamController<_Statuses> statuses;

  setUp(() {
    repo = _MockOrderRepository();
    statuses = StreamController<_Statuses>();
    when(() => repo.watchStatuses(_merchantId))
        .thenAnswer((_) => statuses.stream);
  });

  // Not awaited: close() on a stream nobody listened to never completes.
  tearDown(() => unawaited(statuses.close()));

  OrderDetailsCubit build() => OrderDetailsCubit(repo);

  blocTest<OrderDetailsCubit, OrderDetailsState>(
    'loaded',
    setUp: () =>
        when(() => repo.getOrder(_id)).thenAnswer((_) async => Ok(testOrder)),
    build: build,
    act: (cubit) => cubit.load(_id),
    expect: () => [const OrderDetailsLoading(), OrderDetailsLoaded(testOrder)],
    verify: (_) => verifyNever(() => repo.watchStatuses(any())),
  );

  blocTest<OrderDetailsCubit, OrderDetailsState>(
    'a 404 is not found, not a retryable error',
    setUp: () =>
        when(() => repo.getOrder(_id))
            .thenAnswer((_) async => const Err(NotFoundFailure())),
    build: build,
    act: (cubit) => cubit.load(_id),
    expect: () => const [OrderDetailsLoading(), OrderDetailsNotFound()],
    verify: (cubit) => expect(
      (cubit.state as OrderDetailsNotFound).message,
      'This order could not be found.',
    ),
  );

  blocTest<OrderDetailsCubit, OrderDetailsState>(
    'other errors fail, and retry loads again',
    setUp: () =>
        when(() => repo.getOrder(_id))
            .thenAnswer((_) async => const Err(NoConnectionFailure())),
    build: build,
    act: (cubit) async {
      await cubit.load(_id);
      when(() => repo.getOrder(_id)).thenAnswer((_) async => Ok(testOrder));
      await cubit.retry();
    },
    expect: () => [
      const OrderDetailsLoading(),
      const OrderDetailsFailure(NoConnectionFailure()),
      const OrderDetailsLoading(),
      OrderDetailsLoaded(testOrder),
    ],
  );

  group('live status', () {
    blocTest<OrderDetailsCubit, OrderDetailsState>(
      'updates the chip when this order changes, ignores the others',
      setUp: () =>
          when(() => repo.getOrder(_id)).thenAnswer((_) async => Ok(testOrder)),
      build: build,
      act: (cubit) async {
        await cubit.load(_id, merchantId: _merchantId);
        statuses
          ..add(const Ok({'CF0000001': OrderStatus.cancelled}))
          ..add(const Ok({_id: OrderStatus.outForDelivery}))
          ..add(const Ok({_id: OrderStatus.delivered}));
      },
      expect: () => [
        const OrderDetailsLoading(),
        OrderDetailsLoaded(testOrder),
        OrderDetailsLoaded(testOrder.withStatus(OrderStatus.delivered)),
      ],
    );

    blocTest<OrderDetailsCubit, OrderDetailsState>(
      'a status that arrives before the details is applied to them',
      setUp: () => when(() => repo.getOrder(_id)).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return Ok(testOrder);
      }),
      build: build,
      act: (cubit) async {
        final loading = cubit.load(_id, merchantId: _merchantId);
        statuses.add(const Ok({_id: OrderStatus.delivered}));
        await loading;
      },
      expect: () => [
        const OrderDetailsLoading(),
        OrderDetailsLoaded(testOrder.withStatus(OrderStatus.delivered)),
      ],
    );

    blocTest<OrderDetailsCubit, OrderDetailsState>(
      'a failing live stream keeps the details',
      setUp: () =>
          when(() => repo.getOrder(_id)).thenAnswer((_) async => Ok(testOrder)),
      build: build,
      act: (cubit) async {
        await cubit.load(_id, merchantId: _merchantId);
        statuses.add(const Err(NoConnectionFailure()));
      },
      expect: () => [
        const OrderDetailsLoading(),
        OrderDetailsLoaded(testOrder),
      ],
    );
  });
}
