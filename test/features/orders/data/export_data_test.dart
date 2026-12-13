import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/orders/data/export_data_source.dart';
import 'package:merchant_tracker/features/orders/data/export_repository_impl.dart';
import 'package:merchant_tracker/features/orders/domain/export_record.dart';
import 'package:mocktail/mocktail.dart';

class _MockSource extends Mock implements ExportDataSource {}

const _uid = 'uid-merchant';

void main() {
  group('FirestoreExportDataSource', () {
    late FakeFirebaseFirestore db;
    late FirestoreExportDataSource source;

    setUp(() {
      db = FakeFirebaseFirestore();
      source = FirestoreExportDataSource(db);
    });

    test('a new export has exactly the keys the rules allow', () {
      final data = FirestoreExportDataSource.newExportData(
        fileName: 'orders_all_20261213_1845.xlsx',
        statusFilter: 'all',
        orderCount: 60,
        sizeBytes: 12000,
        dataBase64: 'UEsDBA==',
      );
      expect(data.keys.toSet(), {
        'fileName',
        'statusFilter',
        'orderCount',
        'sizeBytes',
        'dataBase64',
        'createdAt',
      });
      expect(data['createdAt'], FieldValue.serverTimestamp());
      expect(data['orderCount'], 60);
      expect(data['dataBase64'], 'UEsDBA==');
    });

    test(
      'addExport writes under users/{uid}/exports, and reads back',
      () async {
        await source.addExport(
          _uid,
          fileName: 'orders_all_20261213_1845.xlsx',
          statusFilter: 'all',
          orderCount: 2,
          sizeBytes: 5,
          dataBase64: base64Encode([1, 2, 3, 4, 5]),
        );
        final docs = (await db.collection('users/$_uid/exports').get()).docs;
        expect(docs, hasLength(1));
        expect(docs.single.data()['createdAt'], isA<Timestamp>());

        final records = await source.watchExports(_uid).first;
        expect(records.single.fileName, 'orders_all_20261213_1845.xlsx');
        expect(records.single.orderCount, 2);
        expect(records.single.filterLabel, 'All Orders');
        expect(
          await source.base64Of(_uid, records.single.id),
          base64Encode([1, 2, 3, 4, 5]),
        );
      },
    );

    test('newest first; a pending one on top', () {
      ExportRecord r(String id, DateTime? at) => ExportRecord(
        id: id,
        fileName: '$id.xlsx',
        statusFilter: 'delivered',
        orderCount: 1,
        sizeBytes: 1,
        createdAt: at,
      );
      final sorted = FirestoreExportDataSource.newestFirst([
        r('old', DateTime.utc(2026, 12, 1)),
        r('pending', null),
        r('new', DateTime.utc(2026, 12, 13)),
      ]);
      expect(sorted.map((e) => e.id), ['pending', 'new', 'old']);
      expect(sorted.last.filterLabel, 'Delivered');
    });

    test('a document without a file name is skipped', () {
      expect(FirestoreExportDataSource.recordFromFirestore('x', {}), isNull);
    });
  });

  group('ExportRepositoryImpl', () {
    late _MockSource source;
    late ExportRepositoryImpl repo;

    setUp(() {
      source = _MockSource();
      repo = ExportRepositoryImpl(
        source,
        writeTimeout: const Duration(milliseconds: 20),
      );
    });

    void stubAdd(Future<void> Function() answer) => when(
      () => source.addExport(
        any(),
        fileName: any(named: 'fileName'),
        statusFilter: any(named: 'statusFilter'),
        orderCount: any(named: 'orderCount'),
        sizeBytes: any(named: 'sizeBytes'),
        dataBase64: any(named: 'dataBase64'),
      ),
    ).thenAnswer((_) => answer());

    Future<Result<BackupOutcome>> backUp(List<int> bytes) => repo.backUp(
      _uid,
      fileName: 'f.xlsx',
      statusFilter: 'all',
      orderCount: 1,
      bytes: bytes,
    );

    BackupOutcome? outcome(Result<BackupOutcome> r) => switch (r) {
      Ok(:final value) => value,
      Err() => null,
    };

    test('saved: the size and base64 of the bytes are written', () async {
      stubAdd(() async {});
      expect(outcome(await backUp([1, 2, 3])), BackupOutcome.saved);
      verify(
        () => source.addExport(
          _uid,
          fileName: 'f.xlsx',
          statusFilter: 'all',
          orderCount: 1,
          sizeBytes: 3,
          dataBase64: 'AQID',
        ),
      ).called(1);
    });

    test('base64 of 700 KB or more is too large and is not written', () async {
      // 3 bytes become 4 base64 characters.
      final atLimit = List.filled(maxBackupBase64Length * 3 ~/ 4, 0);
      expect(base64Encode(atLimit).length, maxBackupBase64Length);
      expect(outcome(await backUp(atLimit)), BackupOutcome.tooLarge);

      stubAdd(() async {});
      final under = List.filled(maxBackupBase64Length * 3 ~/ 4 - 3, 0);
      expect(outcome(await backUp(under)), BackupOutcome.saved);
      verify(
        () => source.addExport(
          any(),
          fileName: any(named: 'fileName'),
          statusFilter: any(named: 'statusFilter'),
          orderCount: any(named: 'orderCount'),
          sizeBytes: any(named: 'sizeBytes'),
          dataBase64: any(named: 'dataBase64'),
        ),
      ).called(1);
    });

    test('the limit is inside what the rules accept', () {
      expect(maxBackupBase64Length, lessThan(950000));
    });

    test('permission denied is a Forbidden failure', () async {
      stubAdd(
        () => Future.error(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        ),
      );
      final result = await backUp([1]);
      expect((result as Err).failure, isA<ForbiddenFailure>());
    });

    test('no answer in time is queued', () async {
      stubAdd(() => Completer<void>().future);
      expect(outcome(await backUp([1])), BackupOutcome.queued);
    });

    test('fileBytes decodes the base64', () async {
      when(() => source.base64Of(_uid, 'e1')).thenAnswer((_) async => 'AQID');
      final result = await repo.fileBytes(_uid, 'e1');
      expect((result as Ok<List<int>>).value, [1, 2, 3]);
    });

    test('fileBytes: missing or broken base64 is an export failure', () async {
      when(() => source.base64Of(_uid, 'gone')).thenAnswer((_) async => null);
      when(() => source.base64Of(_uid, 'bad')).thenAnswer((_) async => '%%%');
      expect(
        ((await repo.fileBytes(_uid, 'gone')) as Err).failure,
        isA<ExportFailure>(),
      );
      expect(
        ((await repo.fileBytes(_uid, 'bad')) as Err).failure,
        isA<ExportFailure>(),
      );
    });
  });
}
