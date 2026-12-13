import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/remarks/data/remark_data_source.dart';
import 'package:merchant_tracker/features/remarks/data/remark_repository_impl.dart';
import 'package:merchant_tracker/features/remarks/domain/remark.dart';
import 'package:mocktail/mocktail.dart';

import '../remark_fixtures.dart';

class _MockSource extends Mock implements RemarkDataSource {}

void main() {
  late _MockSource source;
  late RemarkRepositoryImpl repo;

  setUpAll(() => registerFallbackValue(testAuthor));

  setUp(() {
    source = _MockSource();
    repo = RemarkRepositoryImpl(
      source,
      writeTimeout: const Duration(milliseconds: 20),
    );
  });

  void stubAdd(Future<void> Function() answer) => when(
    () => source.addRemark(
      any(),
      text: any(named: 'text'),
      tags: any(named: 'tags'),
      author: any(named: 'author'),
    ),
  ).thenAnswer((_) => answer());

  Future<Result<RemarkWrite>> add() => repo.addRemark(
    testRemarkOrderId,
    text: 'Hi',
    tags: const [],
    author: testAuthor,
  );

  test('the server confirming is saved', () async {
    stubAdd(() async {});
    expect(
      await add(),
      isA<Ok<RemarkWrite>>().having((r) => r.value, 'value', RemarkWrite.saved),
    );
  });

  test('permission-denied is the Forbidden failure', () async {
    stubAdd(
      () => Future.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
    );
    expect(
      await add(),
      isA<Err<RemarkWrite>>().having(
        (r) => r.failure,
        'failure',
        isA<ForbiddenFailure>(),
      ),
    );
  });

  test('no answer in time is queued, not failed', () async {
    stubAdd(() => Completer<void>().future);
    expect(
      await add(),
      isA<Ok<RemarkWrite>>().having(
        (r) => r.value,
        'value',
        RemarkWrite.queued,
      ),
    );
  });

  test('a stream error becomes a failure item', () async {
    when(() => source.watchRemarks(testRemarkOrderId)).thenAnswer(
      (_) => Stream.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
    );
    expect(
      await repo.watchRemarks(testRemarkOrderId).first,
      isA<Err<List<Remark>>>().having(
        (r) => r.failure,
        'failure',
        isA<ForbiddenFailure>(),
      ),
    );
  });
}
