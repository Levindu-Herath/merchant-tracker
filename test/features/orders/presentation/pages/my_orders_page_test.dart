import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/features/orders/domain/order_counts.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_summary_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/my_orders_page.dart';
import 'package:merchant_tracker/features/orders/presentation/widgets/order_status_style.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shimmer/shimmer.dart';

class _MockCubit extends MockCubit<OrderSummaryState>
    implements OrderSummaryCubit {}

/// 3,100 drafts, as in the frame, plus a few others.
final _counts = OrderCounts.fromStatuses({
  for (var i = 0; i < 3100; i++) 'D$i': OrderStatus.draft,
  'C1': OrderStatus.confirmed,
  'R1': OrderStatus.rescheduled,
  'F1': OrderStatus.failedToDeliver,
  'F2': OrderStatus.failedToDeliver,
});

void main() {
  late _MockCubit cubit;

  setUp(() {
    cubit = _MockCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, OrderSummaryState state) async {
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(
      cubit,
      const Stream<OrderSummaryState>.empty(),
      initialState: state,
    );
    final router = GoRouter(
      initialLocation: '/orders',
      routes: [
        GoRoute(
          path: '/orders',
          builder: (_, _) => BlocProvider<OrderSummaryCubit>.value(
            value: cubit,
            child: const MyOrdersPage(),
          ),
          routes: [
            GoRoute(
              path: 'status/:status',
              builder: (_, state) =>
                  Text('list ${state.pathParameters['status']}'),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pump();
  }

  testWidgets('eight tiles with live counts', (tester) async {
    await pump(tester, OrderSummaryLoaded(_counts));

    for (final label in [
      'All Orders',
      'Draft',
      'Confirmed',
      'Cancelled',
      'Delivered',
      'Partially Delivered',
      'Rescheduled',
      'Failed To Deliver',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('3.1k'), findsNWidgets(2)); // All Orders and Draft
    expect(find.text('2'), findsOneWidget); // Failed To Deliver
  });

  testWidgets('"3.1k" stays on one line', (tester) async {
    await pump(tester, OrderSummaryLoaded(_counts));

    final draft = find.descendant(
      of: find.byKey(MyOrdersPage.tileKey('draft')),
      matching: find.text('3.1k'),
    );
    final text = tester.widget<Text>(draft);
    expect(text.maxLines, 1);
    expect(text.softWrap, isFalse);
    // One line of ExtraBold 24 is under 40 high; two would be over 55.
    expect(tester.getSize(draft).height, lessThan(40));
  });

  testWidgets('Failed To Deliver and Rescheduled have their own icons', (
    tester,
  ) async {
    await pump(tester, OrderSummaryLoaded(_counts));

    Finder iconIn(String code) => find.descendant(
      of: find.byKey(MyOrdersPage.tileKey(code)),
      matching: find.byType(Icon),
    );
    final failed = tester.widget<Icon>(iconIn('failed_to_deliver')).icon;
    final rescheduled = tester.widget<Icon>(iconIn('rescheduled')).icon;

    expect(failed, OrderStatus.failedToDeliver.icon);
    expect(failed, isNot(Icons.check));
    expect(rescheduled, OrderStatus.rescheduled.icon);
    expect(
      find.descendant(
        of: find.byKey(MyOrdersPage.tileKey('delivered')),
        matching: find.byType(Icon),
      ),
      findsNothing,
      reason: 'Delivered keeps its image, so the two cannot match',
    );
  });

  testWidgets('tapping a tile opens its list', (tester) async {
    await pump(tester, OrderSummaryLoaded(_counts));

    await tester.tap(find.byKey(MyOrdersPage.tileKey('partially_delivered')));
    await tester.pumpAndSettle();
    expect(find.text('list partially_delivered'), findsOneWidget);
  });

  testWidgets('All Orders opens the full list', (tester) async {
    await pump(tester, OrderSummaryLoaded(_counts));

    await tester.tap(find.byKey(MyOrdersPage.tileKey('all')));
    await tester.pumpAndSettle();
    expect(find.text('list all'), findsOneWidget);
  });

  testWidgets('loading shows the shimmer', (tester) async {
    await pump(tester, const OrderSummaryLoading());

    expect(find.byType(Shimmer), findsWidgets);
  });

  testWidgets('permission denied shows the message and Retry', (tester) async {
    await pump(tester, const OrderSummaryFailure(ForbiddenFailure()));

    expect(find.text(const ForbiddenFailure().message), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets('offline shows the offline icon', (tester) async {
    await pump(tester, const OrderSummaryFailure(NoConnectionFailure()));

    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
  });

  testWidgets('empty shows EmptyView', (tester) async {
    await pump(tester, const OrderSummaryEmpty());

    expect(
      find.text('No orders yet. New orders will show here.'),
      findsOneWidget,
    );
  });
}
