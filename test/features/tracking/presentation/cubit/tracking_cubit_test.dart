import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/tracking/domain/tracking_repository.dart';
import 'package:merchant_tracker/features/tracking/presentation/cubit/tracking_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../tracking_fixtures.dart';

class _MockTrackingRepository extends Mock implements TrackingRepository {}

class _MockOrderRepository extends Mock implements OrderRepository {}

const _id = 'CF0004214';
const _merchant = 'MC-0002';

void main() {
  late _MockTrackingRepository tracking;
  late _MockOrderRepository orders;
  late StreamController<Result<Map<String, OrderStatus>>> live;

  final inTransit = testTracking();
  final arrived = testTracking(riderProgress: 0.86);

  setUp(() {
    tracking = _MockTrackingRepository();
    orders = _MockOrderRepository();
    live = StreamController.broadcast();
    when(() => tracking.getTracking(_id))
        .thenAnswer((_) async => Ok(inTransit));
    when(() => orders.watchStatuses(_merchant)).thenAnswer((_) => live.stream);
  });

  tearDown(() => live.close());

  TrackingCubit build() => TrackingCubit(tracking, orders);

  Future<void> tick() => Future<void>.delayed(Duration.zero);

  blocTest<TrackingCubit, TrackingState>(
    'loads the route with the newest checkpoint as status',
    build: build,
    act: (cubit) => cubit.load(_id),
    expect: () => [
      const TrackingLoading(),
      TrackingLoaded(inTransit, status: OrderStatus.inTransit),
    ],
  );

  blocTest<TrackingCubit, TrackingState>(
    'a 404 is "not tracked yet"',
    setUp: () =>
        when(() => tracking.getTracking(_id))
            .thenAnswer((_) async => const Ok(null)),
    build: build,
    act: (cubit) => cubit.load(_id),
    expect: () => [const TrackingLoading(), const TrackingNotStarted()],
  );

  blocTest<TrackingCubit, TrackingState>(
    'an error is a failure, and retry loads',
    setUp: () =>
        when(() => tracking.getTracking(_id))
            .thenAnswer((_) async => const Err(NoConnectionFailure())),
    build: build,
    act: (cubit) async {
      await cubit.load(_id);
      when(() => tracking.getTracking(_id))
          .thenAnswer((_) async => Ok(inTransit));
      await cubit.retry();
    },
    expect: () => [
      const TrackingLoading(),
      const TrackingFailure(NoConnectionFailure()),
      const TrackingLoading(),
      TrackingLoaded(inTransit, status: OrderStatus.inTransit),
    ],
  );

  blocTest<TrackingCubit, TrackingState>(
    'reloads when the status changes in Firestore',
    build: build,
    act: (cubit) async {
      await cubit.load(_id, merchantId: _merchant);
      live.add(const Ok({_id: OrderStatus.inTransit}));
      await tick();
      // The admin moves the order on while the screen is open.
      when(() => tracking.getTracking(_id))
          .thenAnswer((_) async => Ok(arrived));
      live.add(
        const Ok({
          _id: OrderStatus.receivedDestinationWarehouse,
          'CF0003034': OrderStatus.delivered,
        }),
      );
      await tick();
    },
    expect: () => [
      const TrackingLoading(),
      TrackingLoaded(inTransit, status: OrderStatus.inTransit),
      TrackingLoaded(arrived, status: OrderStatus.receivedDestinationWarehouse),
    ],
    verify: (_) => verify(() => tracking.getTracking(_id)).called(2),
  );

  blocTest<TrackingCubit, TrackingState>(
    'other orders changing does not reload',
    build: build,
    act: (cubit) async {
      await cubit.load(_id, merchantId: _merchant);
      live
        ..add(const Ok({_id: OrderStatus.inTransit}))
        ..add(
          const Ok({
            _id: OrderStatus.inTransit,
            'CF0003034': OrderStatus.delivered,
          }),
        );
      await tick();
    },
    verify: (_) => verify(() => tracking.getTracking(_id)).called(1),
  );

  blocTest<TrackingCubit, TrackingState>(
    'the first live status corrects the chip without a reload',
    build: build,
    act: (cubit) async {
      await cubit.load(_id, merchantId: _merchant);
      live.add(const Ok({_id: OrderStatus.outForDelivery}));
      await tick();
    },
    expect: () => [
      const TrackingLoading(),
      TrackingLoaded(inTransit, status: OrderStatus.inTransit),
      TrackingLoaded(inTransit, status: OrderStatus.outForDelivery),
    ],
    verify: (_) => verify(() => tracking.getTracking(_id)).called(1),
  );

  blocTest<TrackingCubit, TrackingState>(
    'a failed reload keeps the map',
    build: build,
    act: (cubit) async {
      await cubit.load(_id, merchantId: _merchant);
      live.add(const Ok({_id: OrderStatus.inTransit}));
      await tick();
      when(() => tracking.getTracking(_id))
          .thenAnswer((_) async => const Err(TimeoutFailure()));
      live.add(const Ok({_id: OrderStatus.receivedDestinationWarehouse}));
      await tick();
    },
    expect: () => [
      const TrackingLoading(),
      TrackingLoaded(inTransit, status: OrderStatus.inTransit),
      TrackingLoaded(
        inTransit,
        status: OrderStatus.receivedDestinationWarehouse,
      ),
    ],
  );

  blocTest<TrackingCubit, TrackingState>(
    'a status change that ends tracking shows "not tracked"',
    build: build,
    act: (cubit) async {
      await cubit.load(_id, merchantId: _merchant);
      live.add(const Ok({_id: OrderStatus.inTransit}));
      await tick();
      when(() => tracking.getTracking(_id))
          .thenAnswer((_) async => const Ok(null));
      live.add(const Ok({_id: OrderStatus.cancelled}));
      await tick();
    },
    expect: () => [
      const TrackingLoading(),
      TrackingLoaded(inTransit, status: OrderStatus.inTransit),
      const TrackingNotStarted(),
    ],
  );
}
