import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/widgets/status_chip.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/domain/order_summary.dart';
import 'package:merchant_tracker/features/orders/presentation/bloc/order_list_bloc.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/order_list_page.dart';
import 'package:merchant_tracker/features/orders/presentation/widgets/order_row.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shimmer/shimmer.dart';

class _MockBloc extends MockBloc<OrderListEvent, OrderListState>
    implements OrderListBloc {}

OrderSummary _order(String id, OrderStatus status, String name) => OrderSummary(
  id: id,
  status: status,
  customerName: name,
  destinationCity: 'Colombo',
  codCents: 100000,
  createdAt: DateTime.utc(2026, 12, 1),
);

final _confirmed = _order('CF0003086', OrderStatus.confirmed, 'Nimal Perera');
final _delivered = _order('CF0003068', OrderStatus.delivered, 'Kasun Silva');

void main() {
  late _MockBloc bloc;

  setUpAll(() => registerFallbackValue(const OrderListRefreshed()));

  setUp(() => bloc = _MockBloc());

  Future<void> pump(WidgetTester tester, OrderListState state) async {
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(bloc, const Stream<OrderListState>.empty(), initialState: state);
    final router = GoRouter(
      initialLocation: '/list',
      routes: [
        GoRoute(
          path: '/list',
          builder: (_, _) => BlocProvider<OrderListBloc>.value(
            value: bloc,
            child: const OrderListPage(),
          ),
        ),
        GoRoute(
          path: '/orders/:id',
          builder: (_, s) => Text('details ${s.pathParameters['id']}'),
        ),
        GoRoute(
          path: '/orders/:id/activity',
          builder: (_, s) => Text('activity ${s.pathParameters['id']}'),
        ),
        GoRoute(
          path: '/orders/:id/track',
          builder: (_, s) => Text('track ${s.pathParameters['id']}'),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pump();
  }

  OrderListLoaded loaded({bool hasMore = false, String query = ''}) =>
      OrderListLoaded(
        items: [_confirmed, _delivered],
        page: 1,
        hasMore: hasMore,
        query: query,
      );

  testWidgets('rows show ID, customer and an order status chip', (
    tester,
  ) async {
    await pump(tester, loaded());

    expect(find.text('All Orders'), findsOneWidget);
    expect(find.text('CF0003086'), findsOneWidget);
    expect(find.text('Nimal Perera'), findsOneWidget);
    expect(find.widgetWithText(StatusChip, 'Confirmed'), findsOneWidget);
    expect(find.widgetWithText(StatusChip, 'Delivered'), findsOneWidget);
    final download = tester.widget<IconButton>(
      find.byKey(OrderListPage.downloadKey),
    );
    expect(download.onPressed, isNull);
  });

  testWidgets('menu hides Track order until the order has left', (
    tester,
  ) async {
    await pump(tester, loaded());

    await tester.tap(find.byKey(OrderRow.menuKey('CF0003086')));
    await tester.pumpAndSettle();
    expect(find.text('View details'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Track order'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(OrderRow.menuKey('CF0003068')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Track order'));
    await tester.pumpAndSettle();
    expect(find.text('track CF0003068'), findsOneWidget);
  });

  testWidgets('tapping a row opens its details', (tester) async {
    await pump(tester, loaded());
    await tester.tap(find.text('CF0003086'));
    await tester.pumpAndSettle();
    expect(find.text('details CF0003086'), findsOneWidget);
  });

  testWidgets('typing sends the search', (tester) async {
    await pump(tester, loaded());
    await tester.enterText(find.byKey(OrderListPage.searchKey), 'kas');
    verify(() => bloc.add(const OrderSearchChanged('kas'))).called(1);
  });

  testWidgets('a search with no loaded match says so', (tester) async {
    await pump(tester, loaded(query: 'zzz'));
    expect(find.text('No loaded orders match "zzz".'), findsOneWidget);
    expect(find.byType(OrderRow), findsNothing);
  });

  testWidgets('Load more asks for the next page', (tester) async {
    await pump(tester, loaded(hasMore: true));
    await tester.tap(find.text('Load more'));
    verify(() => bloc.add(const OrderListNextPageRequested())).called(1);
  });

  testWidgets('loading shows the shimmer skeleton', (tester) async {
    await pump(tester, const OrderListLoading(filter: OrderStatus.delivered));
    expect(find.byType(Shimmer), findsWidgets);
    expect(find.text('Delivered'), findsOneWidget);
  });

  testWidgets('empty shows the empty view', (tester) async {
    await pump(tester, const OrderListEmpty());
    expect(find.text('No orders here yet.'), findsOneWidget);
  });

  testWidgets('failure shows a plain message and Retry refreshes', (
    tester,
  ) async {
    await pump(tester, const OrderListFailure(NoConnectionFailure()));
    expect(find.text(const NoConnectionFailure().message), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(() => bloc.add(any(that: isA<OrderListRefreshed>()))).called(1);
  });
}
