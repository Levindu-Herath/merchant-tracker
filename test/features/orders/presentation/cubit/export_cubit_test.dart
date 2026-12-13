import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/core/services/file_service.dart';
import 'package:merchant_tracker/features/orders/domain/export_record.dart';
import 'package:merchant_tracker/features/orders/domain/export_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order.dart';
import 'package:merchant_tracker/features/orders/domain/order_page.dart';
import 'package:merchant_tracker/features/orders/domain/order_repository.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/orders/domain/order_summary.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/export_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../order_fixtures.dart';

class _MockOrders extends Mock implements OrderRepository {}

class _MockExports extends Mock implements ExportRepository {}

class _MockFiles extends Mock implements FileService {}

const _uid = 'uid-merchant';
const _bytes = [80, 75, 3, 4];
const _path = '/docs/orders_delivered_20261213_1845.xlsx';
// 13:15 UTC is 18:45 in Colombo.
final _now = DateTime.utc(2026, 12, 13, 13, 15);

void main() {
  late _MockOrders orders;
  late _MockExports exports;
  late _MockFiles files;
  late List<List<Order>> built;

  const file = ExportedFile(
    path: _path,
    fileName: 'orders_delivered_20261213_1845.xlsx',
    orderCount: 1,
    sizeBytes: 4,
  );

  setUp(() {
    orders = _MockOrders();
    exports = _MockExports();
    files = _MockFiles();
    built = [];

    when(
      () => orders.getOrders(
        status: OrderStatus.delivered,
        page: 1,
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async => Ok(
        OrderPage(
          items: [
            OrderSummary(
              id: testOrderId,
              status: OrderStatus.delivered,
              customerName: 'Gayani',
              destinationCity: 'Batticaloa',
              codCents: 1,
              createdAt: DateTime.utc(2026, 12),
            ),
          ],
          page: 1,
          limit: 50,
          total: 1,
          hasMore: false,
        ),
      ),
    );
    when(() => orders.getOrder(testOrderId))
        .thenAnswer((_) async => Ok(testOrder));
    when(() => files.saveDocument(any(), any()))
        .thenAnswer((_) async => const Ok(_path));
  });

  ExportCubit build({String? uid = _uid}) => ExportCubit(
    orders: orders,
    exports: exports,
    files: files,
    buildWorkbook: (list) {
      built.add(list);
      return _bytes;
    },
    uid: uid,
    clock: () => _now,
  );

  void stubBackUp(Result<BackupOutcome> result) => when(
    () => exports.backUp(
      any(),
      fileName: any(named: 'fileName'),
      statusFilter: any(named: 'statusFilter'),
      orderCount: any(named: 'orderCount'),
      bytes: any(named: 'bytes'),
    ),
  ).thenAnswer((_) async => result);

  blocTest<ExportCubit, ExportState>(
    'success: progress, then the saved file, backed up',
    setUp: () => stubBackUp(const Ok(BackupOutcome.saved)),
    build: build,
    act: (cubit) => cubit.exportOrders(status: OrderStatus.delivered),
    expect: () => const [
      ExportInProgress(),
      ExportInProgress(total: 1),
      ExportInProgress(done: 1, total: 1),
      ExportReady(file, backup: BackupOutcome.saved),
    ],
    verify: (_) {
      expect(built.single, [testOrder]);
      verify(
        () => files.saveDocument('orders_delivered_20261213_1845.xlsx', _bytes),
      ).called(1);
      verify(
        () => exports.backUp(
          _uid,
          fileName: 'orders_delivered_20261213_1845.xlsx',
          statusFilter: 'delivered',
          orderCount: 1,
          bytes: _bytes,
        ),
      ).called(1);
    },
  );

  blocTest<ExportCubit, ExportState>(
    'too large: the local file is ready, with no backup',
    setUp: () => stubBackUp(const Ok(BackupOutcome.tooLarge)),
    build: build,
    act: (cubit) => cubit.exportOrders(status: OrderStatus.delivered),
    skip: 3,
    expect: () => const [ExportReady(file, backup: BackupOutcome.tooLarge)],
  );

  blocTest<ExportCubit, ExportState>(
    'a Firestore failure still returns the file, and says why',
    setUp: () {
      stubBackUp(const Err(ForbiddenFailure()));
      when(() => files.open(_path, mimeType: xlsxMimeType))
          .thenAnswer((_) async => const Ok(null));
    },
    build: build,
    act: (cubit) async {
      await cubit.exportOrders(status: OrderStatus.delivered);
      // The local file still opens.
      expect(await cubit.open(), isNull);
    },
    skip: 3,
    expect: () => const [
      ExportReady(
        file,
        backup: BackupOutcome.failed,
        backupFailure: ForbiddenFailure(),
      ),
    ],
    verify: (_) =>
        verify(() => files.open(_path, mimeType: xlsxMimeType)).called(1),
  );

  blocTest<ExportCubit, ExportState>(
    'without a signed-in user the file is made but not backed up',
    build: () => build(uid: null),
    act: (cubit) => cubit.exportOrders(status: OrderStatus.delivered),
    skip: 3,
    expect: () => const [
      ExportReady(
        file,
        backup: BackupOutcome.failed,
        backupFailure: SessionExpiredFailure(),
      ),
    ],
    verify: (_) => verifyNever(
      () => exports.backUp(
        any(),
        fileName: any(named: 'fileName'),
        statusFilter: any(named: 'statusFilter'),
        orderCount: any(named: 'orderCount'),
        bytes: any(named: 'bytes'),
      ),
    ),
  );

  blocTest<ExportCubit, ExportState>(
    'no orders for the filter is empty, and nothing is saved',
    setUp: () =>
        when(
          () => orders.getOrders(
            status: OrderStatus.cancelled,
            page: 1,
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => const Ok(
            OrderPage(items: [], page: 1, limit: 50, total: 0, hasMore: false),
          ),
        ),
    build: build,
    act: (cubit) => cubit.exportOrders(status: OrderStatus.cancelled),
    expect: () => const [
      ExportInProgress(),
      ExportInProgress(total: 0),
      ExportEmpty(),
    ],
    verify: (_) => verifyNever(() => files.saveDocument(any(), any())),
  );

  blocTest<ExportCubit, ExportState>(
    'fetching fails: the failure, and no file',
    setUp: () =>
        when(() => orders.getOrder(testOrderId))
            .thenAnswer((_) async => const Err(NoConnectionFailure())),
    build: build,
    act: (cubit) => cubit.exportOrders(status: OrderStatus.delivered),
    skip: 2,
    expect: () => const [ExportFailed(NoConnectionFailure())],
  );

  blocTest<ExportCubit, ExportState>(
    'saving the file fails: the export failure',
    setUp: () =>
        when(() => files.saveDocument(any(), any()))
            .thenAnswer((_) async => const Err(ExportFailure())),
    build: build,
    act: (cubit) => cubit.exportOrders(status: OrderStatus.delivered),
    skip: 3,
    expect: () => const [ExportFailed(ExportFailure())],
  );

  blocTest<ExportCubit, ExportState>(
    'share passes the iPad origin; a failure to open is returned',
    setUp: () {
      stubBackUp(const Ok(BackupOutcome.saved));
      when(() => files.open(_path, mimeType: xlsxMimeType))
          .thenAnswer((_) async => const Err(NoAppToOpenFailure()));
      when(
        () => files.share(
          _path,
          mimeType: xlsxMimeType,
          origin: any(named: 'origin'),
        ),
      ).thenAnswer((_) async => const Ok(null));
    },
    build: build,
    act: (cubit) async {
      await cubit.exportOrders(status: OrderStatus.delivered);
      expect(await cubit.open(), isA<NoAppToOpenFailure>());
      expect(await cubit.share(), isNull);
      cubit.dismiss();
    },
    skip: 4,
    expect: () => const [ExportIdle()],
    verify: (_) =>
        verify(() => files.share(_path, mimeType: xlsxMimeType, origin: null))
            .called(1),
  );

  blocTest<ExportCubit, ExportState>(
    'a second tap while exporting is ignored',
    setUp: () => stubBackUp(const Ok(BackupOutcome.saved)),
    build: build,
    act: (cubit) => Future.wait([
      cubit.exportOrders(status: OrderStatus.delivered),
      cubit.exportOrders(status: OrderStatus.delivered),
    ]),
    verify: (_) => verify(() => files.saveDocument(any(), any())).called(1),
  );
}
