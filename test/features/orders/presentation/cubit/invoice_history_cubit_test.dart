import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/domain/invoice.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/invoice_history_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

const _id = 'CF0003086';

Invoice _invoice(InvoiceStatus status, int day) => Invoice(
  status: status,
  amountCents: 80400,
  actorName: 'Demo Admin',
  actorRole: 'Super Admin',
  createdAt: DateTime.utc(2026, 12, day),
);

void main() {
  late _MockOrderRepository repo;

  setUp(() => repo = _MockOrderRepository());

  void stub(Result<List<Invoice>> result) =>
      when(() => repo.getInvoices(_id)).thenAnswer((_) async => result);

  final invoices = [
    _invoice(InvoiceStatus.paid, 11),
    _invoice(InvoiceStatus.deposited, 9),
    _invoice(InvoiceStatus.approved, 8),
    _invoice(InvoiceStatus.pending, 7),
  ];

  blocTest<InvoiceHistoryCubit, InvoiceHistoryState>(
    'loaded',
    setUp: () => stub(Ok(invoices)),
    build: () => InvoiceHistoryCubit(repo),
    act: (cubit) => cubit.load(_id),
    expect: () => [
      const InvoiceHistoryLoading(),
      InvoiceHistoryLoaded(invoices),
    ],
  );

  blocTest<InvoiceHistoryCubit, InvoiceHistoryState>(
    'an order with no invoice is empty',
    setUp: () => stub(const Ok([])),
    build: () => InvoiceHistoryCubit(repo),
    act: (cubit) => cubit.load(_id),
    expect: () => const [InvoiceHistoryLoading(), InvoiceHistoryEmpty()],
  );

  blocTest<InvoiceHistoryCubit, InvoiceHistoryState>(
    'failure, then retry loads again',
    setUp: () => stub(const Err(NoConnectionFailure())),
    build: () => InvoiceHistoryCubit(repo),
    act: (cubit) async {
      await cubit.load(_id);
      stub(Ok(invoices));
      await cubit.retry();
    },
    expect: () => [
      const InvoiceHistoryLoading(),
      const InvoiceHistoryFailure(NoConnectionFailure()),
      const InvoiceHistoryLoading(),
      InvoiceHistoryLoaded(invoices),
    ],
  );
}
