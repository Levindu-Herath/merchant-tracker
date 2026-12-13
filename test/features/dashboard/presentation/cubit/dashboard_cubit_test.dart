import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/dashboard/domain/dashboard_summary.dart';
import 'package:merchant_tracker/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../dashboard_fixtures.dart';

void main() {
  late MockDashboardRepository repo;

  setUp(() => repo = MockDashboardRepository());

  void stub(Result<DashboardSummary> result) =>
      when(() => repo.getSummary()).thenAnswer((_) async => result);

  blocTest<DashboardCubit, DashboardState>(
    'load: Loading then Loaded',
    setUp: () => stub(const Ok(testSummary)),
    build: () => DashboardCubit(repo),
    act: (cubit) => cubit.load(),
    expect: () => [
      const DashboardLoading(),
      const DashboardLoaded(testSummary),
    ],
  );

  blocTest<DashboardCubit, DashboardState>(
    'load: Loading then Failure',
    setUp: () => stub(const Err(ServerFailure())),
    build: () => DashboardCubit(repo),
    act: (cubit) => cubit.load(),
    expect: () => [
      const DashboardLoading(),
      const DashboardFailure(ServerFailure()),
    ],
  );

  blocTest<DashboardCubit, DashboardState>(
    'retry after a failure: Loading then Loaded',
    setUp: () => stub(const Ok(testSummary)),
    build: () => DashboardCubit(repo),
    seed: () => const DashboardFailure(NoConnectionFailure()),
    act: (cubit) => cubit.load(),
    expect: () => [
      const DashboardLoading(),
      const DashboardLoaded(testSummary),
    ],
  );

  blocTest<DashboardCubit, DashboardState>(
    'no orders: Loading then Empty',
    setUp: () => stub(
      const Ok(
        DashboardSummary(
          ordersCount: 0,
          totalDeliveryChargeCents: 0,
          invoiceValueCents: 0,
          pendingInvoiceCents: 0,
          paidInvoiceCents: 0,
          approvedInvoiceCents: 0,
        ),
      ),
    ),
    build: () => DashboardCubit(repo),
    act: (cubit) => cubit.load(),
    expect: () => [const DashboardLoading(), const DashboardEmpty()],
  );

  blocTest<DashboardCubit, DashboardState>(
    'refresh keeps the cards up: no Loading',
    setUp: () => stub(const Ok(testSummary)),
    build: () => DashboardCubit(repo),
    seed: () => const DashboardLoaded(testSummary),
    act: (cubit) => cubit.refresh(),
    // Same state again, so nothing new is emitted.
    expect: () => <DashboardState>[],
    verify: (_) => verify(() => repo.getSummary()).called(1),
  );

  blocTest<DashboardCubit, DashboardState>(
    'refresh failure shows the error',
    setUp: () => stub(const Err(TimeoutFailure())),
    build: () => DashboardCubit(repo),
    seed: () => const DashboardLoaded(testSummary),
    act: (cubit) => cubit.refresh(),
    expect: () => [const DashboardFailure(TimeoutFailure())],
  );

  final pending = Completer<Result<DashboardSummary>>();
  blocTest<DashboardCubit, DashboardState>(
    'a second load while loading is ignored',
    setUp: () =>
        when(() => repo.getSummary()).thenAnswer((_) => pending.future),
    build: () => DashboardCubit(repo),
    act: (cubit) async {
      unawaited(cubit.load());
      unawaited(cubit.load());
      pending.complete(const Ok(testSummary));
    },
    expect: () => [
      const DashboardLoading(),
      const DashboardLoaded(testSummary),
    ],
    verify: (_) => verify(() => repo.getSummary()).called(1),
  );
}
