import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/export_record.dart';

/// Export copies in Firestore, under `users/{uid}/exports`.
///
/// Errors are thrown or streamed as they come; the repository maps them.
abstract interface class ExportDataSource {
  /// Exports of [uid], newest first, ones still being sent at the top.
  Stream<List<ExportRecord>> watchExports(String uid);

  /// Writes a new export document. Completes when the server has it.
  Future<void> addExport(
    String uid, {
    required String fileName,
    required String statusFilter,
    required int orderCount,
    required int sizeBytes,
    required String dataBase64,
  });

  /// The base64 of export [exportId], or null if it has none.
  Future<String?> base64Of(String uid, String exportId);
}

/// [ExportDataSource] over [FirebaseFirestore].
class FirestoreExportDataSource implements ExportDataSource {
  /// Creates the data source.
  FirestoreExportDataSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _exports(String uid) =>
      _db.collection('users').doc(uid).collection('exports');

  @override
  Stream<List<ExportRecord>> watchExports(String uid) => _exports(uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => newestFirst([
          for (final doc in snapshot.docs)
            ?recordFromFirestore(doc.id, doc.data()),
        ]),
      );

  @override
  Future<void> addExport(
    String uid, {
    required String fileName,
    required String statusFilter,
    required int orderCount,
    required int sizeBytes,
    required String dataBase64,
  }) => _exports(uid).add(
    newExportData(
      fileName: fileName,
      statusFilter: statusFilter,
      orderCount: orderCount,
      sizeBytes: sizeBytes,
      dataBase64: dataBase64,
    ),
  );

  @override
  Future<String?> base64Of(String uid, String exportId) async {
    final doc = await _exports(uid).doc(exportId).get();
    final data = doc.data()?['dataBase64'];
    return data is String ? data : null;
  }

  /// The document for a new export, shaped for the security rules: exactly
  /// these six keys, `dataBase64` a string under 950,000 characters (the
  /// caller checks), and `createdAt == request.time`, so the server
  /// timestamp, never the phone's clock.
  static Map<String, Object> newExportData({
    required String fileName,
    required String statusFilter,
    required int orderCount,
    required int sizeBytes,
    required String dataBase64,
  }) => {
    'fileName': fileName,
    'statusFilter': statusFilter,
    'orderCount': orderCount,
    'sizeBytes': sizeBytes,
    'dataBase64': dataBase64,
    'createdAt': FieldValue.serverTimestamp(),
  };

  /// Maps an `exports` document, or null without a file name. The base64
  /// stays out of the record; it is read only when a file is opened.
  static ExportRecord? recordFromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final fileName = data['fileName'];
    if (fileName is! String || fileName.isEmpty) return null;
    final createdAt = data['createdAt'];
    final statusFilter = data['statusFilter'];
    return ExportRecord(
      id: id,
      fileName: fileName,
      statusFilter: statusFilter is String ? statusFilter : exportAllStatuses,
      orderCount: _int(data['orderCount']),
      sizeBytes: _int(data['sizeBytes']),
      createdAt: createdAt is Timestamp ? createdAt.toDate().toUtc() : null,
    );
  }

  /// Pending exports first, then newest first. Stable for equal times.
  static List<ExportRecord> newestFirst(List<ExportRecord> records) {
    final indexed = records.indexed.toList()
      ..sort((a, b) {
        final byTime = switch ((a.$2.createdAt, b.$2.createdAt)) {
          (null, null) => 0,
          (null, _) => -1,
          (_, null) => 1,
          (final at?, final bt?) => bt.compareTo(at),
        };
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [for (final (_, record) in indexed) record];
  }

  static int _int(Object? value) => value is num ? value.toInt() : 0;
}
