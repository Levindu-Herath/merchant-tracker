import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/order_event.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

typedef _Events = Result<List<OrderEvent>>;

const _id = 'CF0003086';

OrderEvent _event(OrderStatus status, int hour) => OrderEvent(
  status: status,
  note: '',
  actorName: 'Demo Admin',
  actorRole: 'Super Admin',
  createdAt: DateTime.utc(2026, 12, 7, hour),
);

void main() {
  late _MockOrderRepository repo;
  late StreamController<_Events> live;

  final confirmed = _event(OrderStatus.confirmed, 9);
  final inTransit = _event(OrderStatus.inTransit, 12);
  final delivered = _event(OrderStatus.delivered, 15);

  setUp(() {
    repo = _MockOrderRepository();
    // Broadcast: retry listens again, as Firestore allows.
    live = StreamController<_Events>.broadcast();
    when(() => repo.watchEvents(_id)).thenAnswer((_) => live.stream);
  });

  tearDown(() => live.close());

  OrderHistoryCubit build() => OrderHistoryCubit(repo);

  void stubHistory(Result<List<OrderEvent>> result) =>
      when(() => repo.getHistory(_id)).thenAnswer((_) async => result);

  blocTest<OrderHistoryCubit, OrderHistoryState>(
    'loaded from REST, newest first',
    setUp: () => stubHistory(Ok([inTransit, confirmed])),
    build: build,
    act: (cubit) => cubit.load(_id),
    expect: () => [
      const OrderHistoryLoading(),
      OrderHistoryLoaded([inTransit, confirmed]),
    ],
  );

  blocTest<OrderHistoryCubit, OrderHistoryState>(
    'a live event appears at the top, and a repeat of a REST event is not '
    'doubled',
    setUp: () => stubHistory(Ok([inTransit, confirmed])),
    build: build,
    act: (cubit) async {
      await cubit.load(_id);
      // Firestore holds every event, including the ones REST returned.
      live.add(Ok([delivered, inTransit, confirmed]));
    },
    expect: () => [
      const OrderHistoryLoading(),
      OrderHistoryLoaded([inTransit, confirmed]),
      OrderHistoryLoaded([delivered, inTransit, confirmed]),
    ],
  );

  blocTest<OrderHistoryCubit, OrderHistoryState>(
    'live events that arrive before REST are merged in once it lands',
    setUp: () => when(() => repo.getHistory(_id)).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return Ok([confirmed]);
    }),
    build: build,
    act: (cubit) async {
      final loading = cubit.load(_id);
      // Subscribed, REST still on its way.
      await Future<void>.delayed(Duration.zero);
      live.add(Ok([delivered]));
      await loading;
    },
    expect: () => [
      const OrderHistoryLoading(),
      OrderHistoryLoaded([delivered, confirmed]),
    ],
  );

  blocTest<OrderHistoryCubit, OrderHistoryState>(
    'empty, then a first live event shows the timeline',
    setUp: () => stubHistory(const Ok([])),
    build: build,
    act: (cubit) async {
      await cubit.load(_id);
      live.add(Ok([confirmed]));
    },
    expect: () => [
      const OrderHistoryLoading(),
      const OrderHistoryEmpty(),
      OrderHistoryLoaded([confirmed]),
    ],
  );

  blocTest<OrderHistoryCubit, OrderHistoryState>(
    'a REST failure shows the failure, and retry loads again',
    setUp: () => stubHistory(const Err(ServerFailure())),
    build: build,
    act: (cubit) async {
      await cubit.load(_id);
      stubHistory(Ok([confirmed]));
      await cubit.retry();
    },
    expect: () => [
      const OrderHistoryLoading(),
      const OrderHistoryFailure(ServerFailure()),
      const OrderHistoryLoading(),
      OrderHistoryLoaded([confirmed]),
    ],
  );

  blocTest<OrderHistoryCubit, OrderHistoryState>(
    'a failing live stream keeps the REST history',
    setUp: () => stubHistory(Ok([confirmed])),
    build: build,
    act: (cubit) async {
      await cubit.load(_id);
      live.add(const Err(ForbiddenFailure()));
    },
    expect: () => [
      const OrderHistoryLoading(),
      OrderHistoryLoaded([confirmed]),
    ],
  );
}
