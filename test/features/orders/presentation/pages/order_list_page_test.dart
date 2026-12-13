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
import 'package:merchant_tracker/features/orders/domain/export_record.dart';
import 'package:merchant_tracker/features/orders/presentation/bloc/order_list_bloc.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/export_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/order_list_page.dart';
import 'package:merchant_tracker/features/orders/presentation/widgets/export_ready_sheet.dart';
import 'package:merchant_tracker/features/orders/presentation/widgets/order_row.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shimmer/shimmer.dart';

class _MockBloc extends MockBloc<OrderListEvent, OrderListState>
    implements OrderListBloc {}

class _MockExport extends MockCubit<ExportState> implements ExportCubit {}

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
  late _MockExport export;

  setUpAll(() => registerFallbackValue(const OrderListRefreshed()));

  setUp(() {
    bloc = _MockBloc();
    export = _MockExport();
    when(() => export.exportOrders(status: any(named: 'status')))
        .thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester,
    OrderListState state, {
    ExportState exportState = const ExportIdle(),
    Stream<ExportState> exportChanges = const Stream.empty(),
  }) async {
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(bloc, const Stream<OrderListState>.empty(), initialState: state);
    whenListen(export, exportChanges, initialState: exportState);
    final router = GoRouter(
      initialLocation: '/list',
      routes: [
        GoRoute(
          path: '/list',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<OrderListBloc>.value(value: bloc),
              BlocProvider<ExportCubit>.value(value: export),
            ],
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

  group('export', () {
    const file = ExportedFile(
      path: '/docs/orders_confirmed_20261213_1845.xlsx',
      fileName: 'orders_confirmed_20261213_1845.xlsx',
      orderCount: 2,
      sizeBytes: 9000,
    );
    final confirmedList = OrderListLoaded(
      filter: OrderStatus.confirmed,
      items: [_confirmed],
      page: 1,
      hasMore: false,
    );

    testWidgets('the download icon exports the current filter', (tester) async {
      await pump(tester, confirmedList);
      await tester.tap(find.byKey(OrderListPage.downloadKey));
      verify(() => export.exportOrders(status: OrderStatus.confirmed))
          .called(1);
    });

    testWidgets('disabled until the list has loaded', (tester) async {
      await pump(tester, const OrderListLoading());
      final button = tester.widget<IconButton>(
        find.byKey(OrderListPage.downloadKey),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('shows progress while exporting', (tester) async {
      await pump(
        tester,
        confirmedList,
        exportState: const ExportInProgress(done: 3, total: 12),
      );
      expect(find.byKey(OrderListPage.downloadKey), findsNothing);
      expect(find.bySemanticsLabel('Exporting 3 of 12 orders'), findsOneWidget);
    });

    testWidgets('ready: Open and Share, and "Too large to back up"', (
      tester,
    ) async {
      when(() => export.state)
          .thenReturn(const ExportReady(file, backup: BackupOutcome.tooLarge));
      await pump(
        tester,
        confirmedList,
        exportChanges: Stream.value(
          const ExportReady(file, backup: BackupOutcome.tooLarge),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Excel file ready'), findsOneWidget);
      expect(find.text('orders_confirmed_20261213_1845.xlsx'), findsOneWidget);
      expect(find.text('2 orders'), findsOneWidget);
      expect(find.text('Too large to back up'), findsOneWidget);
      expect(find.byKey(ExportReadySheet.openKey), findsOneWidget);
      expect(find.byKey(ExportReadySheet.shareKey), findsOneWidget);
    });

    testWidgets('a failed backup still offers the file, with a snackbar', (
      tester,
    ) async {
      const ready = ExportReady(
        file,
        backup: BackupOutcome.failed,
        backupFailure: ForbiddenFailure(),
      );
      when(() => export.state).thenReturn(ready);
      when(() => export.open()).thenAnswer((_) async => null);
      await pump(tester, confirmedList, exportChanges: Stream.value(ready));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Saved on this phone, but the backup to your account "
          "didn't go through.",
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ExportReadySheet.openKey));
      await tester.pump();
      verify(() => export.open()).called(1);
    });

    testWidgets('a failed export says so, with Retry', (tester) async {
      await pump(
        tester,
        confirmedList,
        exportChanges: Stream.value(const ExportFailed(NoConnectionFailure())),
      );
      // Let the snackbar slide in before tapping its action.
      await tester.pumpAndSettle();
      expect(find.text(const NoConnectionFailure().message), findsOneWidget);
      await tester.tap(find.text('Retry'));
      verify(() => export.exportOrders(status: OrderStatus.confirmed))
          .called(1);
    });
  });
}
