import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/core/services/file_service.dart';
import 'package:merchant_tracker/features/orders/domain/export_record.dart';
import 'package:merchant_tracker/features/orders/domain/export_repository.dart';
import 'package:merchant_tracker/features/orders/presentation/cubit/exports_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockExports extends Mock implements ExportRepository {}

class _MockFiles extends Mock implements FileService {}

const _uid = 'uid-merchant';

final _record = ExportRecord(
  id: 'e1',
  fileName: 'orders_all_20261213_1845.xlsx',
  statusFilter: 'all',
  orderCount: 60,
  sizeBytes: 12000,
  createdAt: DateTime.utc(2026, 12, 13, 13, 15),
);

void main() {
  late _MockExports exports;
  late _MockFiles files;
  late StreamController<Result<List<ExportRecord>>> records;

  setUp(() {
    exports = _MockExports();
    files = _MockFiles();
    // Broadcast: retry listens again, as Firestore allows.
    records = StreamController.broadcast();
    when(() => exports.watchExports(_uid)).thenAnswer((_) => records.stream);
  });

  tearDown(() => records.close());

  ExportsCubit build() => ExportsCubit(exports, files);

  Future<void> loaded(ExportsCubit cubit) async {
    await cubit.watch(_uid);
    records.add(Ok([_record]));
    await Future<void>.delayed(Duration.zero);
  }

  blocTest<ExportsCubit, ExportsState>(
    'past exports, live',
    build: build,
    act: (cubit) async {
      await loaded(cubit);
      final newer = ExportRecord(
        id: 'e2',
        fileName: 'orders_delivered_20261213_1900.xlsx',
        statusFilter: 'delivered',
        orderCount: 12,
        sizeBytes: 4000,
        createdAt: null,
      );
      records.add(Ok([newer, _record]));
    },
    expect: () => [
      const ExportsLoading(),
      ExportsLoaded([_record]),
      isA<ExportsLoaded>().having((s) => s.records, 'records', hasLength(2)),
    ],
  );

  blocTest<ExportsCubit, ExportsState>(
    'none yet is empty',
    build: build,
    act: (cubit) async {
      await cubit.watch(_uid);
      records.add(const Ok([]));
    },
    expect: () => const [ExportsLoading(), ExportsEmpty()],
  );

  blocTest<ExportsCubit, ExportsState>(
    'a stream error is a failure; retry listens again',
    build: build,
    act: (cubit) async {
      await cubit.watch(_uid);
      records.add(const Err(ForbiddenFailure()));
      await Future<void>.delayed(Duration.zero);
      await cubit.retry();
      records.add(Ok([_record]));
    },
    expect: () => [
      const ExportsLoading(),
      const ExportsFailure(ForbiddenFailure()),
      const ExportsLoading(),
      ExportsLoaded([_record]),
    ],
  );

  blocTest<ExportsCubit, ExportsState>(
    'open rebuilds the file from base64 and opens it, with a spinner',
    setUp: () {
      when(() => exports.fileBytes(_uid, 'e1'))
          .thenAnswer((_) async => const Ok([1, 2, 3]));
      when(
        () => files.saveTemporary(any(), any()),
      ).thenAnswer((_) async => const Ok('/tmp/orders_all_20261213_1845.xlsx'));
      when(() => files.open(any(), mimeType: any(named: 'mimeType')))
          .thenAnswer((_) async => const Ok(null));
    },
    build: build,
    act: (cubit) async {
      await loaded(cubit);
      expect(await cubit.open(_record), isNull);
    },
    skip: 2,
    expect: () => [
      ExportsLoaded([_record], openingId: 'e1'),
      ExportsLoaded([_record]),
    ],
    verify: (_) {
      verify(
        () => files.saveTemporary('orders_all_20261213_1845.xlsx', [1, 2, 3]),
      ).called(1);
      verify(
        () => files.open(
          '/tmp/orders_all_20261213_1845.xlsx',
          mimeType: xlsxMimeType,
        ),
      ).called(1);
    },
  );

  blocTest<ExportsCubit, ExportsState>(
    'a copy that cannot be read returns the failure and opens nothing',
    setUp: () =>
        when(() => exports.fileBytes(_uid, 'e1'))
            .thenAnswer((_) async => const Err(NoConnectionFailure())),
    build: build,
    act: (cubit) async {
      await loaded(cubit);
      expect(await cubit.open(_record), isA<NoConnectionFailure>());
    },
    skip: 2,
    expect: () => [
      ExportsLoaded([_record], openingId: 'e1'),
      ExportsLoaded([_record]),
    ],
    verify: (_) =>
        verifyNever(() => files.open(any(), mimeType: any(named: 'mimeType'))),
  );

  blocTest<ExportsCubit, ExportsState>(
    'no app to open it is returned for a snackbar',
    setUp: () {
      when(() => exports.fileBytes(_uid, 'e1'))
          .thenAnswer((_) async => const Ok([1]));
      when(() => files.saveTemporary(any(), any()))
          .thenAnswer((_) async => const Ok('/tmp/f.xlsx'));
      when(() => files.open(any(), mimeType: any(named: 'mimeType')))
          .thenAnswer((_) async => const Err(NoAppToOpenFailure()));
    },
    build: build,
    act: (cubit) async {
      await loaded(cubit);
      expect(await cubit.open(_record), isA<NoAppToOpenFailure>());
    },
  );
}
