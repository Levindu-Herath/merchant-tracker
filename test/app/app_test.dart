import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/app.dart';
import 'package:merchant_tracker/core/di/injection.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/core/services/file_service.dart';
import 'package:merchant_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:merchant_tracker/features/auth/presentation/pages/login_page.dart';
import 'package:merchant_tracker/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:merchant_tracker/features/dashboard/presentation/cubit/status_stats_cubit.dart';
import 'package:merchant_tracker/features/orders/domain/export_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order.dart';
import 'package:merchant_tracker/features/orders/domain/order_event.dart';
import 'package:merchant_tracker/features/orders/domain/order_page.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/domain/order_summary.dart';
import 'package:merchant_tracker/features/orders/presentation/bloc/order_list_bloc.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/export_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/exports_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/invoice_history_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_summary_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/order_activity_page.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/order_details_page.dart';
import 'package:merchant_tracker/features/remarks/domain/remark_repository.dart';
import 'package:merchant_tracker/features/remarks/presentation/cubit/remarks_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/my_orders_page.dart';
import 'package:mocktail/mocktail.dart';

import '../features/auth/auth_fixtures.dart';
import '../features/dashboard/dashboard_fixtures.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

class _MockRemarkRepository extends Mock implements RemarkRepository {}

class _MockExportRepository extends Mock implements ExportRepository {}

class _MockFileService extends Mock implements FileService {}

void main() {
  late MockAuthRepository repo;
  late MockRememberMeStore rememberMe;

  setUp(() async {
    repo = MockAuthRepository();
    rememberMe = MockRememberMeStore();
    when(() => repo.hasSession).thenReturn(false);
    when(() => repo.restoreSession()).thenAnswer((_) async => const Ok(null));
    when(
      () => repo.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => const Ok(testMerchant));
    when(() => repo.signOut()).thenAnswer((_) async => const Ok<void>(null));
    when(() => rememberMe.isEnabled()).thenAnswer((_) async => false);
    when(() => rememberMe.setEnabled(any())).thenAnswer((_) async {});
    when(() => rememberMe.clear()).thenAnswer((_) async {});

    await getIt.reset();
    getIt.registerLazySingleton<AuthBloc>(
      () => AuthBloc(repository: repo, rememberMe: rememberMe),
    );
    final dashboard = MockDashboardRepository();
    when(() => dashboard.getSummary())
        .thenAnswer((_) async => const Ok(testSummary));
    when(() => dashboard.getStatusSummary())
        .thenAnswer((_) async => Ok(testStatusRows()));
    getIt
      ..registerFactory(() => DashboardCubit(dashboard))
      ..registerFactory(() => StatusStatsCubit(dashboard));
    final orders = _MockOrderRepository();
    when(() => orders.watchStatuses(any())).thenAnswer(
      (_) => Stream.value(const Ok({'CF0003034': OrderStatus.delivered})),
    );
    when(() => orders.getOrders(status: OrderStatus.delivered)).thenAnswer(
      (_) async => Ok(
        OrderPage(
          items: [
            OrderSummary(
              id: 'CF0003034',
              status: OrderStatus.delivered,
              customerName: 'Nimal Perera',
              destinationCity: 'Colombo',
              codCents: 250000,
              createdAt: DateTime.utc(2026, 12, 1),
            ),
          ],
          page: 1,
          limit: 20,
          total: 1,
          hasMore: false,
        ),
      ),
    );
    when(() => orders.getHistory('CF0003034')).thenAnswer(
      (_) async => Ok([
        OrderEvent(
          status: OrderStatus.delivered,
          note: 'Collected COD Rs. 250.00',
          actorName: 'Demo Admin',
          actorRole: 'Super Admin',
          createdAt: DateTime.utc(2023, 6, 2, 9, 19),
        ),
      ]),
    );
    when(() => orders.getInvoices('CF0003034'))
        .thenAnswer((_) async => const Ok([]));
    when(() => orders.watchEvents('CF0003034'))
        .thenAnswer((_) => const Stream.empty());
    final exports = _MockExportRepository();
    when(() => exports.watchExports(any()))
        .thenAnswer((_) => Stream.value(const Ok([])));
    final remarks = _MockRemarkRepository();
    when(() => remarks.watchRemarks('CF0003034'))
        .thenAnswer((_) => Stream.value(const Ok([])));
    when(() => orders.getOrder('CF0003034')).thenAnswer(
      (_) async => Ok(
        Order(
          id: 'CF0003034',
          status: OrderStatus.delivered,
          codCents: 25000,
          deliveryChargeCents: 45000,
          weightKg: 1,
          createdAt: DateTime.utc(2023, 6, 2, 9, 19),
          merchant: const OrderMerchant(
            name: 'Iphone Store',
            code: 'MC-0002',
            pickupAddress: '280, Duplication Road, Colombo',
            originCity: 'Nugegoda',
            originWarehouse: 'Trans Express',
          ),
          customer: const OrderCustomer(
            name: 'Mr. John Deo',
            city: 'Nugegoda',
            phone: '0777678340',
            destinationCity: 'Colombo 01',
            destinationWarehouse: 'Trans Express',
          ),
        ),
      ),
    );
    getIt
      ..registerFactory(() => OrderSummaryCubit(orders))
      ..registerFactory(() => OrderListBloc(orders))
      ..registerFactory(() => OrderDetailsCubit(orders))
      ..registerFactory(() => OrderHistoryCubit(orders))
      ..registerFactory(() => InvoiceHistoryCubit(orders))
      ..registerFactory(() => RemarksCubit(remarks))
      ..registerFactoryParam<ExportCubit, String?, void>(
        (uid, _) => ExportCubit(
          orders: orders,
          exports: exports,
          files: _MockFileService(),
          buildWorkbook: (_) => const [],
          uid: uid,
        ),
      )
      ..registerFactory(() => ExportsCubit(exports, _MockFileService()));
  });

  testWidgets('signed out lands on login, sign in opens the dashboard, '
      'drawer navigates and logs out', (tester) async {
    // The Figma frame size, so the Dashboard cards fit as designed.
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.byKey(LoginPage.submitKey), findsOneWidget);

    await tester.enterText(find.byKey(LoginPage.emailKey), 'shop@example.com');
    await tester.enterText(find.byKey(LoginPage.passwordKey), 'pw');
    await tester.tap(find.byKey(LoginPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Orders Statistics'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('show details'), 100);
    await tester.tap(find.text('show details'));
    await tester.pumpAndSettle();
    expect(find.text('Status Statistics'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Orders Statistics'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Orders'));
    await tester.pumpAndSettle();
    expect(find.text('My Orders'), findsWidgets);

    expect(find.byKey(MyOrdersPage.tileKey('all')), findsOneWidget);
    await tester.tap(find.byKey(MyOrdersPage.tileKey('delivered')));
    await tester.pumpAndSettle();
    expect(find.text('Delivered'), findsWidgets);
    await tester.tap(find.text('CF0003034'));
    await tester.pumpAndSettle();
    expect(find.text('View Order Details'), findsOneWidget);
    expect(find.text('Iphone Store'), findsOneWidget);
    await tester.tap(find.byKey(OrderDetailsPage.activityKey));
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('DELIVERED'), findsOneWidget);
    await tester.tap(find.text('General Remark'));
    await tester.pumpAndSettle();
    expect(find.text('No remarks yet. Add the first one.'), findsOneWidget);

    await tester.tap(find.byKey(OrderActivityPage.closeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(OrderDetailsPage.closeKey));
    await tester.pumpAndSettle();
    expect(find.text('CF0003034'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exports'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No exports yet. Use the download button on an order list to make '
        'one.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byKey(LoginPage.submitKey), findsOneWidget);
    verify(() => rememberMe.clear()).called(1);
  });

  testWidgets('wrong password shows the generic message', (tester) async {
    when(
      () => repo.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => const Err(InvalidCredentialsFailure()));

    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(LoginPage.emailKey), 'shop@example.com');
    await tester.enterText(find.byKey(LoginPage.passwordKey), 'nope');
    await tester.tap(find.byKey(LoginPage.submitKey));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.byKey(LoginPage.submitKey), findsOneWidget);
  });
}
