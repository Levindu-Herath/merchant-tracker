import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/remarks/data/remark_data_source.dart';
import 'package:merchant_tracker/features/remarks/domain/remark.dart';

import '../remark_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreRemarkDataSource source;

  const path = 'orders/$testRemarkOrderId/remarks';

  setUp(() {
    db = FakeFirebaseFirestore();
    source = FirestoreRemarkDataSource(db);
  });

  Timestamp at(int day) =>
      Timestamp.fromDate(DateTime.utc(2026, 12, day, 14, 58));

  group('newRemarkData matches the rules', () {
    // Built after setUp, so FieldValue binds to the fake Firestore.
    Map<String, Object> data() => FirestoreRemarkDataSource.newRemarkData(
      text: '  Stock sold out \n',
      tags: [RemarkTag.deliveryTime, RemarkTag.callFirst],
      author: testAuthor,
    );

    test('exactly the six allowed keys', () {
      expect(data().keys.toSet(), {
        'text',
        'tags',
        'authorUid',
        'authorName',
        'createdAt',
        'readBy',
      });
    });

    test('values: trimmed text, tag codes, caller uid, merchant name', () {
      final d = data();
      expect(d['text'], 'Stock sold out');
      expect(d['tags'], ['delivery-time', 'call-first']);
      expect(d['authorUid'], 'uid-merchant');
      expect(d['authorName'], 'Iphone Store');
      expect(d['readBy'], isEmpty);
      expect(d['readBy'], isA<List<String>>());
    });

    test('createdAt is the server timestamp, so it equals request.time', () {
      expect(data()['createdAt'], FieldValue.serverTimestamp());
    });
  });

  group('addRemark', () {
    test('writes one document with those fields', () async {
      await source.addRemark(
        testRemarkOrderId,
        text: 'Fragile',
        tags: const [RemarkTag.fragile],
        author: testAuthor,
      );

      final docs = (await db.collection(path).get()).docs;
      expect(docs, hasLength(1));
      final data = docs.single.data();
      expect(data['text'], 'Fragile');
      expect(data['tags'], ['fragile']);
      expect(data['authorUid'], testAuthor.uid);
      expect(data['readBy'], isEmpty);
      expect(data['createdAt'], isA<Timestamp>());
    });
  });

  group('watchRemarks', () {
    test('maps documents, newest first, read-by as a count', () async {
      await db.doc('$path/a').set({
        'text': 'Older',
        'tags': ['stock'],
        'authorUid': 'u1',
        'authorName': 'Mr. Emma Deo',
        'createdAt': at(4),
        'readBy': ['x', 'y'],
      });
      await db.doc('$path/b').set({
        'text': 'Newer',
        'tags': <String>[],
        'authorUid': 'u2',
        'authorName': 'Mr. John Deo',
        'createdAt': at(8),
        'readBy': ['x'],
      });

      final remarks = await source.watchRemarks(testRemarkOrderId).first;
      expect(remarks.map((r) => r.id), ['b', 'a']);
      expect(remarks.last.tags, ['stock']);
      expect(remarks.last.readByCount, 2);
      expect(remarks.first.createdAt, DateTime.utc(2026, 12, 8, 14, 58));
      expect(remarks.first.createdAt!.isUtc, isTrue);
    });
  });

  group('remarkFromFirestore', () {
    test('no text is skipped', () {
      expect(FirestoreRemarkDataSource.remarkFromFirestore('x', {}), isNull);
      expect(
        FirestoreRemarkDataSource.remarkFromFirestore('x', {'text': ''}),
        isNull,
      );
    });

    test('a pending server timestamp is null: still being sent', () {
      final remark = FirestoreRemarkDataSource.remarkFromFirestore('x', {
        'text': 'Hi',
        'createdAt': null,
      })!;
      expect(remark.isPending, isTrue);
      expect(remark.tags, isEmpty);
      expect(remark.readByCount, 0);
      expect(remark.authorName, '');
    });

    test('odd tag values are dropped', () {
      final remark = FirestoreRemarkDataSource.remarkFromFirestore('x', {
        'text': 'Hi',
        'tags': ['fragile', 3, '', null],
      })!;
      expect(remark.tags, ['fragile']);
    });
  });

  test('newestFirst puts pending remarks on top', () {
    final sorted = FirestoreRemarkDataSource.newestFirst([
      testRemark('old', day: 4),
      testRemark('pending', pending: true),
      testRemark('new', day: 8),
    ]);
    expect(sorted.map((r) => r.id), ['pending', 'new', 'old']);
  });

  test('RemarkTag labels fall back to the stored code', () {
    expect(RemarkTag.labelFor('call-first'), 'Call first');
    expect(RemarkTag.labelFor('vip'), 'vip');
  });
}
