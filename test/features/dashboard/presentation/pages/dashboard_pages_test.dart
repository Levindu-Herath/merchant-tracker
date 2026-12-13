import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:merchant_tracker/features/dashboard/presentation/cubit/status_stats_cubit.dart';
import 'package:merchant_tracker/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:merchant_tracker/features/dashboard/presentation/pages/status_stats_page.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shimmer/shimmer.dart';

import '../../dashboard_fixtures.dart';

class _MockDashboardCubit extends MockCubit<DashboardState>
    implements DashboardCubit {}

class _MockStatusStatsCubit extends MockCubit<StatusStatsState>
    implements StatusStatsCubit {}

/// Hosts [page] in a router so `context.push` and the drawer work.
Widget _host<C extends StateStreamableSource<Object?>>(C cubit, Widget page) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (_, _) => BlocProvider<C>.value(value: cubit, child: page),
        routes: [
          GoRoute(
            path: 'status',
            builder: (_, _) => const Scaffold(body: Text('status route')),
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const Scaffold(body: Text('notifications route')),
      ),
    ],
  );
  return MaterialApp.router(theme: AppTheme.light, routerConfig: router);
}

/// The Figma frame size, 375 x 812.
void _usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1125, 2436)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('DashboardPage', () {
    late _MockDashboardCubit cubit;

    setUp(() {
      cubit = _MockDashboardCubit();
      when(() => cubit.load()).thenAnswer((_) async {});
      when(() => cubit.refresh()).thenAnswer((_) async {});
    });

    Future<void> pump(WidgetTester tester, DashboardState state) async {
      _usePhoneScreen(tester);
      whenListen(
        cubit,
        const Stream<DashboardState>.empty(),
        initialState: state,
      );
      await tester.pumpWidget(
        _host<DashboardCubit>(cubit, const DashboardPage()),
      );
      await tester.pump();
    }

    testWidgets('loading shows the shimmer', (tester) async {
      await pump(tester, const DashboardLoading());

      expect(find.byType(Shimmer), findsWidgets);
    });

    testWidgets('loaded shows the figures and the fixed footer', (
      tester,
    ) async {
      await pump(tester, const DashboardLoaded(testSummary));

      expect(find.text('Orders Statistics'), findsOneWidget);
      expect(find.text('Finance Statistics'), findsOneWidget);
      expect(find.text('60'), findsOneWidget); // orders count
      expect(find.text('26.3k'), findsOneWidget); // LKR 26,300
      expect(find.text('3.2M'), findsOneWidget); // invoice value
      await tester.scrollUntilVisible(find.text('Powered by curfox.lk'), 100);
      expect(find.text('Powered by curfox.lk'), findsOneWidget);
      expect(find.textContaining('Powerd'), findsNothing);
    });

    testWidgets('show details opens Status Statistics', (tester) async {
      await pump(tester, const DashboardLoaded(testSummary));

      await tester.scrollUntilVisible(find.text('show details'), 100);
      await tester.tap(find.text('show details'));
      await tester.pumpAndSettle();

      expect(find.text('status route'), findsOneWidget);
    });

    testWidgets('the bell opens Notifications', (tester) async {
      await pump(tester, const DashboardLoaded(testSummary));

      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();

      expect(find.text('notifications route'), findsOneWidget);
    });

    testWidgets('failure shows the message and Retry reloads', (tester) async {
      await pump(tester, const DashboardFailure(ServerFailure()));

      expect(find.text(const ServerFailure().message), findsOneWidget);
      await tester.tap(find.text('Retry'));
      verify(() => cubit.load()).called(1);
    });

    testWidgets('empty shows EmptyView', (tester) async {
      await pump(tester, const DashboardEmpty());

      expect(
        find.text('No orders yet. Your totals will show here.'),
        findsOneWidget,
      );
    });
  });

  group('StatusStatsPage', () {
    late _MockStatusStatsCubit cubit;
    final rows = testStatusRows();

    setUp(() {
      cubit = _MockStatusStatsCubit();
      when(() => cubit.load()).thenAnswer((_) async {});
      when(() => cubit.refresh()).thenAnswer((_) async {});
    });

    Future<void> pump(WidgetTester tester, StatusStatsState state) async {
      _usePhoneScreen(tester);
      whenListen(
        cubit,
        const Stream<StatusStatsState>.empty(),
        initialState: state,
      );
      await tester.pumpWidget(
        _host<StatusStatsCubit>(cubit, const StatusStatsPage()),
      );
      await tester.pump();
    }

    testWidgets('shows six rows and see more', (tester) async {
      await pump(tester, StatusStatsLoaded(rows: rows));

      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Cancelled'), findsNothing);
      await tester.ensureVisible(find.byKey(StatusStatsPage.seeMoreKey));
      await tester.tap(find.byKey(StatusStatsPage.seeMoreKey));
      verify(() => cubit.toggleShowAll()).called(1);
    });

    testWidgets('see more reveals the rest', (tester) async {
      await pump(tester, StatusStatsLoaded(rows: rows, showAll: true));

      await tester.scrollUntilVisible(find.text('Cancelled'), 200);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('see less'), findsOneWidget);
    });

    testWidgets('an open row shows orders, charge and ratio', (tester) async {
      await pump(
        tester,
        StatusStatsLoaded(rows: rows, expanded: const {OrderStatus.draft}),
      );

      expect(find.text('No of Orders'), findsOneWidget);
      expect(find.text('Delivery Charge'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1,250.00'), findsOneWidget);
      expect(find.text('Ratio   :   5%'), findsOneWidget);
    });

    testWidgets('tapping a row toggles it', (tester) async {
      await pump(tester, StatusStatsLoaded(rows: rows));

      await tester.tap(find.byKey(StatusStatsPage.rowKey('confirmed')));
      verify(() => cubit.toggle(OrderStatus.confirmed)).called(1);
    });

    testWidgets('failure shows Retry', (tester) async {
      await pump(tester, const StatusStatsFailure(NoConnectionFailure()));

      await tester.tap(find.text('Retry'));
      verify(() => cubit.load()).called(1);
    });

    testWidgets('loading shows the shimmer; empty shows EmptyView', (
      tester,
    ) async {
      await pump(tester, const StatusStatsLoading());
      expect(find.byType(Shimmer), findsWidgets);

      await pump(tester, const StatusStatsEmpty());
      expect(find.text('No status data yet.'), findsOneWidget);
    });
  });
}
