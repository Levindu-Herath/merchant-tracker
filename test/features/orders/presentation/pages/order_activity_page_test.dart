import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/invoice.dart';
import 'package:merchant_tracker/features/orders/domain/order_event.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/invoice_history_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:merchant_tracker/features/orders/presentation/pages/order_activity_page.dart';
import 'package:merchant_tracker/features/remarks/domain/remark.dart';
import 'package:merchant_tracker/features/remarks/domain/remark_repository.dart';
import 'package:merchant_tracker/features/remarks/presentation/cubit/remarks_cubit.dart';
import 'package:merchant_tracker/features/remarks/presentation/widgets/add_remark_sheet.dart';
import 'package:merchant_tracker/features/remarks/presentation/widgets/remarks_tab.dart';
import 'package:mocktail/mocktail.dart';

import '../../../remarks/remark_fixtures.dart';

class _MockHistory extends MockCubit<OrderHistoryState>
    implements OrderHistoryCubit {}

class _MockInvoices extends MockCubit<InvoiceHistoryState>
    implements InvoiceHistoryCubit {}

class _MockRemarkRepository extends Mock implements RemarkRepository {}

final _delivered = OrderEvent(
  status: OrderStatus.delivered,
  note: 'Collected COD Rs. 250.00. Rider: Test 09 Rider',
  actorName: 'Demo Admin',
  actorRole: 'Super Admin',
  createdAt: DateTime.utc(2026, 12, 7, 16, 25),
);

final _approved = Invoice(
  status: InvoiceStatus.approved,
  amountCents: 80400,
  actorName: 'Demo Admin',
  actorRole: 'Super Admin',
  createdAt: DateTime.utc(2026, 12, 8),
);

void main() {
  late _MockHistory history;
  late _MockInvoices invoices;
  late _MockRemarkRepository remarkRepo;
  late StreamController<Result<List<Remark>>> remarks;
  late RemarksCubit remarksCubit;

  setUpAll(() => registerFallbackValue(testAuthor));

  setUp(() {
    history = _MockHistory();
    invoices = _MockInvoices();
    remarkRepo = _MockRemarkRepository();
    remarks = StreamController.broadcast();
    when(() => remarkRepo.watchRemarks(testRemarkOrderId))
        .thenAnswer((_) => remarks.stream);
    remarksCubit = RemarksCubit(remarkRepo);
  });

  tearDown(() async {
    await remarksCubit.close();
    await remarks.close();
  });

  void stubAdd(Future<Result<RemarkWrite>> Function() answer) => when(
    () => remarkRepo.addRemark(
      any(),
      text: any(named: 'text'),
      tags: any(named: 'tags'),
      author: any(named: 'author'),
    ),
  ).thenAnswer((_) => answer());

  Future<void> pump(
    WidgetTester tester, {
    ActivityTab tab = ActivityTab.history,
    OrderHistoryState historyState = const OrderHistoryEmpty(),
    InvoiceHistoryState invoiceState = const InvoiceHistoryEmpty(),
    List<Remark>? remarkList,
  }) async {
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(
      history,
      const Stream<OrderHistoryState>.empty(),
      initialState: historyState,
    );
    whenListen(
      invoices,
      const Stream<InvoiceHistoryState>.empty(),
      initialState: invoiceState,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<OrderHistoryCubit>.value(value: history),
            BlocProvider<InvoiceHistoryCubit>.value(value: invoices),
            BlocProvider<RemarksCubit>.value(value: remarksCubit),
          ],
          child: OrderActivityPage(orderId: testRemarkOrderId, initialTab: tab),
        ),
      ),
    );
    await remarksCubit.watch(testRemarkOrderId, author: testAuthor);
    remarks.add(Ok(remarkList ?? const []));
    await tester.pump();
    await tester.pump();
  }

  test('tab query values', () {
    expect(ActivityTab.fromQuery('remarks'), ActivityTab.remarks);
    expect(ActivityTab.fromQuery('invoices'), ActivityTab.invoices);
    expect(ActivityTab.fromQuery(null), ActivityTab.history);
    expect(ActivityTab.fromQuery('nope'), ActivityTab.history);
  });

  testWidgets('three tabs; history shows status, note, actor and role', (
    tester,
  ) async {
    await pump(tester, historyState: OrderHistoryLoaded([_delivered]));

    expect(find.text('Order History'), findsOneWidget);
    expect(find.text('Invoice History'), findsOneWidget);
    expect(find.text('General Remark'), findsOneWidget);
    expect(find.text('DELIVERED'), findsOneWidget);
    expect(
      find.text('Collected COD Rs. 250.00. Rider: Test 09 Rider'),
      findsOneWidget,
    );
    expect(find.text('Demo Admin'), findsOneWidget);
    expect(find.text('Super Admin'), findsOneWidget);
    expect(find.text('DA'), findsOneWidget);
  });

  testWidgets('invoices show the step and the LKR amount', (tester) async {
    await pump(
      tester,
      tab: ActivityTab.invoices,
      invoiceState: InvoiceHistoryLoaded([_approved]),
    );
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('LKR 804.00'), findsOneWidget);
  });

  testWidgets('an order with no invoice says so', (tester) async {
    await pump(tester, tab: ActivityTab.invoices);
    expect(find.text('No invoice for this order yet.'), findsOneWidget);
  });

  testWidgets('history failure offers Retry', (tester) async {
    when(() => history.retry()).thenAnswer((_) async {});
    await pump(
      tester,
      historyState: const OrderHistoryFailure(ServerFailure()),
    );
    await tester.tap(find.text('Retry'));
    verify(() => history.retry()).called(1);
  });

  group('remarks', () {
    testWidgets('rows line up, with tags, date and read-by count', (
      tester,
    ) async {
      await pump(
        tester,
        tab: ActivityTab.remarks,
        remarkList: [
          testRemark('a', tags: ['fragile', 'call-first'], readBy: 2),
          testRemark('b'),
        ],
      );

      expect(find.text('Fragile'), findsOneWidget);
      expect(find.text('Call first'), findsOneWidget);
      expect(find.text('No Specified Tags'), findsOneWidget);
      // 14:58 UTC is 20:28 in Colombo, as in the frame.
      expect(find.text('08/12/2026 20:28'), findsNWidgets(2));
      expect(find.text('2'), findsOneWidget);

      // Every colon in the same column: the Figma fix.
      final colons = find
          .text(':')
          .evaluate()
          .map(
            (e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dx,
          );
      expect(colons.toSet(), hasLength(1));
      // And every value starts in the same column.
      final values = [
        'Mr. John Deo',
        'Stock sold out',
        '08/12/2026 20:28',
      ].map((t) => tester.getTopLeft(find.text(t).first).dx);
      expect(values.toSet(), hasLength(1));
    });

    testWidgets('a remark being sent says so', (tester) async {
      await pump(
        tester,
        tab: ActivityTab.remarks,
        remarkList: [testRemark('p', pending: true)],
      );
      expect(find.text('Sending…'), findsOneWidget);
    });

    testWidgets('empty shows a prompt and the Add remark button', (
      tester,
    ) async {
      await pump(tester, tab: ActivityTab.remarks);
      expect(find.text('No remarks yet. Add the first one.'), findsOneWidget);
      expect(find.byKey(RemarksTab.addKey), findsOneWidget);
    });

    testWidgets('adding: blank text shows the validation message', (
      tester,
    ) async {
      await pump(tester, tab: ActivityTab.remarks);
      await tester.tap(find.byKey(RemarksTab.addKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AddRemarkSheet.saveKey));
      await tester.pump();
      expect(find.text('Write a remark first.'), findsOneWidget);
    });

    testWidgets('adding: Save shows a spinner, then closes with a message', (
      tester,
    ) async {
      final done = Completer<Result<RemarkWrite>>();
      stubAdd(() => done.future);
      await pump(tester, tab: ActivityTab.remarks);
      await tester.tap(find.byKey(RemarksTab.addKey));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(AddRemarkSheet.textKey), 'Fragile');
      await tester.tap(find.widgetWithText(FilterChip, 'Fragile'));
      await tester.tap(find.widgetWithText(FilterChip, 'Call first'));
      await tester.pump();
      await tester.tap(find.byKey(AddRemarkSheet.saveKey));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      verify(
        () => remarkRepo.addRemark(
          testRemarkOrderId,
          text: 'Fragile',
          tags: [RemarkTag.fragile, RemarkTag.callFirst],
          author: testAuthor,
        ),
      ).called(1);

      done.complete(const Ok(RemarkWrite.saved));
      await tester.pumpAndSettle();
      expect(find.byKey(AddRemarkSheet.textKey), findsNothing);
      expect(find.text('Remark added.'), findsOneWidget);
    });

    testWidgets('adding: permission denied shows a snackbar, keeps the text', (
      tester,
    ) async {
      stubAdd(() async => const Err(ForbiddenFailure()));
      await pump(tester, tab: ActivityTab.remarks);
      await tester.tap(find.byKey(RemarksTab.addKey));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(AddRemarkSheet.textKey), 'Hello');
      await tester.tap(find.byKey(AddRemarkSheet.saveKey));
      await tester.pumpAndSettle();

      expect(find.text(const ForbiddenFailure().message), findsOneWidget);
      expect(find.text('Hello'), findsOneWidget);
    });
  });
}
