import 'dart:async';
import 'dart:convert';

import '../../../core/error/failures.dart';
import '../../../core/error/firebase_failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/export_record.dart';
import '../domain/export_repository.dart';
import 'export_data_source.dart';

/// [ExportRepository] over Firestore. Never throws.
class ExportRepositoryImpl implements ExportRepository {
  /// Creates the repository. A write the server has not confirmed within
  /// [writeTimeout] is reported as [BackupOutcome.queued].
  ExportRepositoryImpl(
    this._source, {
    this.writeTimeout = const Duration(seconds: 10),
  });

  final ExportDataSource _source;

  /// How long to wait for the server before calling a write queued.
  final Duration writeTimeout;

  @override
  Stream<Result<List<ExportRecord>>> watchExports(String uid) => _source
      .watchExports(uid)
      .transform(
        StreamTransformer.fromHandlers(
          handleData: (records, sink) => sink.add(Ok(records)),
          handleError: (error, stack, sink) {
            _log('watchExports', error, stack);
            sink.add(Err(firestoreFailure(error)));
          },
        ),
      );

  @override
  Future<Result<BackupOutcome>> backUp(
    String uid, {
    required String fileName,
    required String statusFilter,
    required int orderCount,
    required List<int> bytes,
  }) async {
    final base64 = base64Encode(bytes);
    if (base64.length >= maxBackupBase64Length) {
      return const Ok(BackupOutcome.tooLarge);
    }
    try {
      await _source
          .addExport(
            uid,
            fileName: fileName,
            statusFilter: statusFilter,
            orderCount: orderCount,
            sizeBytes: bytes.length,
            dataBase64: base64,
          )
          .timeout(writeTimeout);
      return const Ok(BackupOutcome.saved);
    } on TimeoutException {
      // Offline, Firestore keeps the write and sends it later.
      return const Ok(BackupOutcome.queued);
    } catch (error, stack) {
      _log('backUp', error, stack);
      return Err(firestoreFailure(error));
    }
  }

  @override
  Future<Result<List<int>>> fileBytes(String uid, String exportId) async {
    try {
      final data = await _source.base64Of(uid, exportId);
      if (data == null) return const Err(ExportFailure());
      return Ok(base64Decode(data));
    } on FormatException catch (error, stack) {
      _log('fileBytes', error, stack);
      return const Err(ExportFailure());
    } catch (error, stack) {
      _log('fileBytes', error, stack);
      return Err(firestoreFailure(error));
    }
  }

  void _log(String op, Object error, StackTrace stack) => AppLogger.error(
    'Exports $op failed',
    error: error,
    stackTrace: stack,
    name: 'exports',
  );
}
