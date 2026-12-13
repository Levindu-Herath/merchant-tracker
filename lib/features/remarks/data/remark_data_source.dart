import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/remark.dart';

/// General Remarks in Firestore, under `orders/{orderId}/remarks`.
///
/// Streams forward Firestore errors (such as `permission-denied`) as
/// errors; the repository turns them into failures.
abstract interface class RemarkDataSource {
  /// Remarks of [orderId], newest first, pending ones at the top.
  Stream<List<Remark>> watchRemarks(String orderId);

  /// Writes a new remark. Completes when the server has it.
  Future<void> addRemark(
    String orderId, {
    required String text,
    required List<RemarkTag> tags,
    required RemarkAuthor author,
  });
}

/// [RemarkDataSource] over [FirebaseFirestore].
class FirestoreRemarkDataSource implements RemarkDataSource {
  /// Creates the data source.
  FirestoreRemarkDataSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _remarks(String orderId) =>
      _db.collection('orders').doc(orderId).collection('remarks');

  @override
  Stream<List<Remark>> watchRemarks(String orderId) {
    return _remarks(orderId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => newestFirst([
            for (final doc in snapshot.docs)
              ?remarkFromFirestore(doc.id, doc.data()),
          ]),
        );
  }

  @override
  Future<void> addRemark(
    String orderId, {
    required String text,
    required List<RemarkTag> tags,
    required RemarkAuthor author,
  }) =>
      _remarks(orderId)
          .add(newRemarkData(text: text, tags: tags, author: author));

  /// The document for a new remark, shaped for the security rules:
  /// exactly these six keys, `authorUid` the caller's uid, text 1 to 500
  /// characters, `createdAt == request.time` (so the server timestamp,
  /// never the phone's clock), and nobody has read it yet.
  static Map<String, Object> newRemarkData({
    required String text,
    required List<RemarkTag> tags,
    required RemarkAuthor author,
  }) => {
    'text': text.trim(),
    'tags': [for (final tag in tags) tag.code],
    'authorUid': author.uid,
    'authorName': author.name,
    'createdAt': FieldValue.serverTimestamp(),
    'readBy': <String>[],
  };

  /// Maps a `remarks` document, or null if it has no text, so one bad
  /// document cannot break the list.
  ///
  /// `createdAt` is null on a remark this phone just wrote and the server
  /// has not confirmed: snapshot listeners cannot estimate a pending
  /// server timestamp, so the remark shows as being sent.
  static Remark? remarkFromFirestore(String id, Map<String, dynamic> data) {
    final text = data['text'];
    if (text is! String || text.isEmpty) return null;
    final createdAt = data['createdAt'];
    final tags = data['tags'];
    final readBy = data['readBy'];
    return Remark(
      id: id,
      text: text,
      tags: [
        if (tags is List)
          for (final tag in tags)
            if (tag is String && tag.isNotEmpty) tag,
      ],
      authorUid: _string(data['authorUid']),
      authorName: _string(data['authorName']),
      createdAt: createdAt is Timestamp ? createdAt.toDate().toUtc() : null,
      readByCount: readBy is List ? readBy.length : 0,
    );
  }

  /// Pending remarks first, then newest first. Stable for equal times.
  static List<Remark> newestFirst(List<Remark> remarks) {
    final indexed = remarks.indexed.toList()
      ..sort((a, b) {
        final at = a.$2.createdAt;
        final bt = b.$2.createdAt;
        final byTime = switch ((at, bt)) {
          (null, null) => 0,
          (null, _) => -1,
          (_, null) => 1,
          (final at?, final bt?) => bt.compareTo(at),
        };
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [for (final (_, remark) in indexed) remark];
  }

  static String _string(Object? value) => value is String ? value : '';
}
