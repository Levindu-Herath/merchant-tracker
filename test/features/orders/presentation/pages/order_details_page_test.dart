import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/widgets/status_chip.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/order_details_page.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shimmer/shimmer.dart';

import '../../order_fixtures.dart';

class _MockCubit extends MockCubit<OrderDetailsState>
    implements OrderDetailsCubit {}

void main() {
  late _MockCubit cubit;

  setUp(() {
    cubit = _MockCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  /// Opens the sheet at [location]. `/orders` is the screen underneath:
  /// started there and pushed is "from the list"; started on the sheet
  /// is "opened directly", as a notification does.
  Future<GoRouter> pump(
    WidgetTester tester,
    OrderDetailsState state, {
    bool direct = false,
    Stream<OrderDetailsState> changes = const Stream.empty(),
  }) async {
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(cubit, changes, initialState: state);
    final router = GoRouter(
      initialLocation: direct ? '/orders/CF0003086' : '/orders',
      routes: [
        GoRoute(
          path: '/orders',
          builder: (_, _) => const Scaffold(body: Text('under')),
          routes: [
            GoRoute(
              path: ':id',
              pageBuilder: (_, s) => OrderDetailsPage.sheetPage(
                key: s.pageKey,
                child: BlocProvider<OrderDetailsCubit>.value(
                  value: cubit,
                  child: OrderDetailsPage(orderId: s.pathParameters['id']!),
                ),
              ),
              routes: [
                GoRoute(
                  path: 'activity',
                  builder: (_, s) => Text('activity ${s.pathParameters['id']}'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    if (!direct) {
      unawaited(router.push('/orders/CF0003086'));
    }
    // Past the slide-in; not pumpAndSettle, the shimmer never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return router;
  }

  testWidgets('timeline shows order, merchant and customer', (tester) async {
    await pump(tester, OrderDetailsLoaded(testOrder));

    expect(find.text('View Order Details'), findsOneWidget);
    expect(find.text('CF0003086'), findsOneWidget);
    expect(find.text('COD: LKR 96,980.00'), findsOneWidget);
    expect(find.text('Weight: 0.7kg'), findsOneWidget);
    // 12:34 UTC is 18:04 in Colombo.
    expect(find.text('Created on: 06/12/2026 18:04'), findsOneWidget);
    expect(find.text('Merchant Details'), findsOneWidget);
    expect(find.text('MC-0002'), findsOneWidget);
    expect(find.text('Origin Warehouse: Colombo Central Hub'), findsOneWidget);
    expect(find.text('Customer Details'), findsOneWidget);
    expect(find.text('gayani@example.com'), findsOneWidget);
    expect(find.text('Destination City: Batticaloa'), findsOneWidget);
    // The list stays visible behind the sheet.
    expect(find.text('under', skipOffstage: false), findsOneWidget);
  });

  testWidgets('the status chip follows the state', (tester) async {
    await pump(
      tester,
      OrderDetailsLoaded(testOrder),
      changes: Stream.value(
        OrderDetailsLoaded(testOrder.withStatus(OrderStatus.delivered)),
      ),
    );
    expect(find.widgetWithText(StatusChip, 'Out for Delivery'), findsNothing);
    expect(find.widgetWithText(StatusChip, 'Delivered'), findsOneWidget);
  });

  testWidgets('the chevron opens the activity tabs', (tester) async {
    await pump(tester, OrderDetailsLoaded(testOrder));
    await tester.tap(find.byKey(OrderDetailsPage.activityKey));
    await tester.pumpAndSettle();
    expect(find.text('activity CF0003086'), findsOneWidget);
  });

  testWidgets('close returns to the list', (tester) async {
    await pump(tester, OrderDetailsLoaded(testOrder));
    await tester.tap(find.byKey(OrderDetailsPage.closeKey));
    await tester.pumpAndSettle();
    expect(find.text('View Order Details'), findsNothing);
    expect(find.text('under'), findsOneWidget);
  });

  testWidgets('opened directly, it shows over My Orders and closes to it', (
    tester,
  ) async {
    await pump(tester, OrderDetailsLoaded(testOrder), direct: true);
    expect(find.text('View Order Details'), findsOneWidget);
    await tester.tap(find.byKey(OrderDetailsPage.closeKey));
    await tester.pumpAndSettle();
    expect(find.text('View Order Details'), findsNothing);
    expect(find.text('under'), findsOneWidget);
  });

  testWidgets('loading shows the shimmer', (tester) async {
    await pump(tester, const OrderDetailsLoading());
    expect(find.byType(Shimmer), findsOneWidget);
  });

  testWidgets('not found says so and Back closes the sheet', (tester) async {
    await pump(tester, const OrderDetailsNotFound());
    expect(find.text('This order could not be found.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('View Order Details'), findsNothing);
  });

  testWidgets('other errors offer Retry', (tester) async {
    await pump(tester, const OrderDetailsFailure(ServerFailure()));
    expect(find.text(const ServerFailure().message), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(() => cubit.retry()).called(1);
  });
}
