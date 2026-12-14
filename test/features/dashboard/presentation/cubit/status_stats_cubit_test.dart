import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/dashboard/domain/status_summary.dart';
import 'package:merchant_tracker/features/dashboard/presentation/cubit/status_stats_cubit.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:mocktail/mocktail.dart';

import '../../dashboard_fixtures.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

typedef _Statuses = Result<Map<String, OrderStatus>>;

void main() {
  late MockDashboardRepository repo;
  late _MockOrderRepository orders;
  late StreamController<_Statuses> live;
  final rows = testStatusRows();

  setUp(() {
    repo = MockDashboardRepository();
    orders = _MockOrderRepository();
    live = StreamController<_Statuses>.broadcast();
    when(() => orders.watchStatuses('MC-0002')).thenAnswer((_) => live.stream);
  });

  tearDown(() => live.close());

  StatusStatsCubit build() => StatusStatsCubit(
    repo,
    orders,
    liveTimeout: const Duration(milliseconds: 50),
  );

  void stub(Result<List<StatusSummary>> result) =>
      when(() => repo.getStatusSummary()).thenAnswer((_) async => result);

  blocTest<StatusStatsCubit, StatusStatsState>(
    'load: Loading then Loaded',
    setUp: () => stub(Ok(rows)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [const StatusStatsLoading(), StatusStatsLoaded(rows: rows)],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'load: Loading then Failure',
    setUp: () => stub(const Err(NoConnectionFailure())),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const StatusStatsLoading(),
      const StatusStatsFailure(NoConnectionFailure()),
    ],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'retry after a failure: Loading then Loaded',
    setUp: () => stub(Ok(rows)),
    build: build,
    seed: () => const StatusStatsFailure(ServerFailure()),
    act: (cubit) => cubit.load(),
    expect: () => [const StatusStatsLoading(), StatusStatsLoaded(rows: rows)],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'an empty list: Loading then Empty',
    setUp: () => stub(const Ok([])),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [const StatusStatsLoading(), const StatusStatsEmpty()],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'toggle opens and closes a row',
    build: build,
    seed: () => StatusStatsLoaded(rows: rows),
    act: (cubit) => cubit
      ..toggle(OrderStatus.pickupRiderAssigned)
      ..toggle(OrderStatus.delivered)
      ..toggle(OrderStatus.pickupRiderAssigned),
    expect: () => [
      StatusStatsLoaded(
        rows: rows,
        expanded: const {OrderStatus.pickupRiderAssigned},
      ),
      StatusStatsLoaded(
        rows: rows,
        expanded: const {
          OrderStatus.pickupRiderAssigned,
          OrderStatus.delivered,
        },
      ),
      StatusStatsLoaded(rows: rows, expanded: const {OrderStatus.delivered}),
    ],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'see more shows every row, see less goes back to six',
    build: build,
    seed: () => StatusStatsLoaded(rows: rows),
    act: (cubit) => cubit
      ..toggleShowAll()
      ..toggleShowAll(),
    expect: () => [
      StatusStatsLoaded(rows: rows, showAll: true),
      StatusStatsLoaded(rows: rows),
    ],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'refresh keeps open rows and see more',
    setUp: () => stub(Ok(rows.take(8).toList())),
    build: build,
    seed: () => StatusStatsLoaded(
      rows: rows,
      expanded: const {OrderStatus.draft},
      showAll: true,
    ),
    act: (cubit) => cubit.refresh(),
    expect: () => [
      StatusStatsLoaded(
        rows: rows.take(8).toList(),
        expanded: const {OrderStatus.draft},
        showAll: true,
      ),
    ],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'toggles before loading are ignored',
    build: build,
    act: (cubit) => cubit
      ..toggle(OrderStatus.draft)
      ..toggleShowAll(),
    expect: () => <StatusStatsState>[],
  );

  group('live counts', () {
    // Mock rows: draft 3, confirmed 6, ... Live: 2 confirmed, 1 delivered,
    // 1 cancelled. Counts and ratios follow live; charges stay from mock.
    const statuses = {
      'CF0001': OrderStatus.confirmed,
      'CF0002': OrderStatus.confirmed,
      'CF0003': OrderStatus.delivered,
      'CF0004': OrderStatus.cancelled,
    };
    final mockRows = rows.take(2).toList(); // draft, confirmed

    StatusSummary rowOf(OrderStatus status) =>
        rows.firstWhere((r) => r.status == status);

    final liveRows = [
      StatusSummary(
        status: OrderStatus.draft,
        count: 0,
        deliveryChargeCents: rowOf(OrderStatus.draft).deliveryChargeCents,
        ratio: 0,
      ),
      StatusSummary(
        status: OrderStatus.confirmed,
        count: 2,
        deliveryChargeCents: rowOf(OrderStatus.confirmed).deliveryChargeCents,
        ratio: 0.5,
      ),
      // Live-only statuses follow, with no mock charge to show.
      const StatusSummary(
        status: OrderStatus.delivered,
        count: 1,
        deliveryChargeCents: 0,
        ratio: 0.25,
      ),
      const StatusSummary(
        status: OrderStatus.cancelled,
        count: 1,
        deliveryChargeCents: 0,
        ratio: 0.25,
      ),
    ];

    blocTest<StatusStatsCubit, StatusStatsState>(
      'count and ratio come from the live statuses, charge from the mock',
      setUp: () => stub(Ok(mockRows)),
      build: build,
      act: (cubit) async {
        final loading = cubit.load(merchantId: 'MC-0002');
        await Future<void>.delayed(Duration.zero);
        live.add(const Ok(statuses));
        await loading;
      },
      expect: () => [
        const StatusStatsLoading(),
        StatusStatsLoaded(rows: liveRows),
      ],
    );

    blocTest<StatusStatsCubit, StatusStatsState>(
      'a live change updates the counts and keeps open rows',
      setUp: () => stub(Ok(mockRows)),
      build: build,
      act: (cubit) async {
        final loading = cubit.load(merchantId: 'MC-0002');
        await Future<void>.delayed(Duration.zero);
        live.add(const Ok(statuses));
        await loading;
        cubit.toggle(OrderStatus.confirmed);
        live.add(Ok({...statuses, 'CF0002': OrderStatus.delivered}));
        await Future<void>.delayed(Duration.zero);
      },
      skip: 2,
      expect: () => [
        StatusStatsLoaded(
          rows: liveRows,
          expanded: const {OrderStatus.confirmed},
        ),
        StatusStatsLoaded(
          rows: [
            liveRows[0],
            StatusSummary(
              status: OrderStatus.confirmed,
              count: 1,
              deliveryChargeCents: liveRows[1].deliveryChargeCents,
              ratio: 0.25,
            ),
            const StatusSummary(
              status: OrderStatus.delivered,
              count: 2,
              deliveryChargeCents: 0,
              ratio: 0.5,
            ),
            liveRows[3],
          ],
          expanded: const {OrderStatus.confirmed},
        ),
      ],
    );

    blocTest<StatusStatsCubit, StatusStatsState>(
      'no live statuses yet: the mock counts after the timeout',
      setUp: () => stub(Ok(mockRows)),
      build: build,
      act: (cubit) => cubit.load(merchantId: 'MC-0002'),
      expect: () => [
        const StatusStatsLoading(),
        StatusStatsLoaded(rows: mockRows),
      ],
    );

    blocTest<StatusStatsCubit, StatusStatsState>(
      'no live orders at all: Empty',
      setUp: () => stub(Ok(mockRows)),
      build: build,
      act: (cubit) async {
        final loading = cubit.load(merchantId: 'MC-0002');
        await Future<void>.delayed(Duration.zero);
        live.add(const Ok({}));
        await loading;
      },
      expect: () => [const StatusStatsLoading(), const StatusStatsEmpty()],
    );
  });

  group('visible rows', () {
    test('the first six until see more', () {
      final state = StatusStatsLoaded(rows: rows);

      expect(rows, hasLength(13));
      expect(state.hasMore, isTrue);
      expect(state.visibleRows, rows.take(6).toList());
      expect(state.copyWith(showAll: true).visibleRows, rows);
    });

    test('six or fewer rows: no see more', () {
      final state = StatusStatsLoaded(rows: rows.take(6).toList());

      expect(state.hasMore, isFalse);
      expect(state.visibleRows, hasLength(6));
    });
  });
}
