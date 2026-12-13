import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/dashboard/domain/status_summary.dart';
import 'package:merchant_tracker/features/dashboard/presentation/cubit/status_stats_cubit.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:mocktail/mocktail.dart';

import '../../dashboard_fixtures.dart';

void main() {
  late MockDashboardRepository repo;
  final rows = testStatusRows();

  setUp(() => repo = MockDashboardRepository());

  void stub(Result<List<StatusSummary>> result) =>
      when(() => repo.getStatusSummary()).thenAnswer((_) async => result);

  blocTest<StatusStatsCubit, StatusStatsState>(
    'load: Loading then Loaded',
    setUp: () => stub(Ok(rows)),
    build: () => StatusStatsCubit(repo),
    act: (cubit) => cubit.load(),
    expect: () => [const StatusStatsLoading(), StatusStatsLoaded(rows: rows)],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'load: Loading then Failure',
    setUp: () => stub(const Err(NoConnectionFailure())),
    build: () => StatusStatsCubit(repo),
    act: (cubit) => cubit.load(),
    expect: () => [
      const StatusStatsLoading(),
      const StatusStatsFailure(NoConnectionFailure()),
    ],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'retry after a failure: Loading then Loaded',
    setUp: () => stub(Ok(rows)),
    build: () => StatusStatsCubit(repo),
    seed: () => const StatusStatsFailure(ServerFailure()),
    act: (cubit) => cubit.load(),
    expect: () => [const StatusStatsLoading(), StatusStatsLoaded(rows: rows)],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'an empty list: Loading then Empty',
    setUp: () => stub(const Ok([])),
    build: () => StatusStatsCubit(repo),
    act: (cubit) => cubit.load(),
    expect: () => [const StatusStatsLoading(), const StatusStatsEmpty()],
  );

  blocTest<StatusStatsCubit, StatusStatsState>(
    'toggle opens and closes a row',
    build: () => StatusStatsCubit(repo),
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
    build: () => StatusStatsCubit(repo),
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
    build: () => StatusStatsCubit(repo),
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
    build: () => StatusStatsCubit(repo),
    act: (cubit) => cubit
      ..toggle(OrderStatus.draft)
      ..toggleShowAll(),
    expect: () => <StatusStatsState>[],
  );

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
