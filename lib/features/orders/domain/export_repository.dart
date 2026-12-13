import '../../../core/error/result.dart';
import 'export_record.dart';

/// Firestore copies of Excel exports, at `users/{uid}/exports`.
abstract interface class ExportRepository {
  /// The user's exports, newest first. Errors arrive as [Err] items.
  Stream<Result<List<ExportRecord>>> watchExports(String uid);

  /// Backs up [bytes] as base64. Returns [BackupOutcome.tooLarge] without
  /// writing when the base64 is [maxBackupBase64Length] or longer, and
  /// [BackupOutcome.queued] when offline. An [Err] means the write failed.
  Future<Result<BackupOutcome>> backUp(
    String uid, {
    required String fileName,
    required String statusFilter,
    required int orderCount,
    required List<int> bytes,
  });

  /// The .xlsx bytes of export [exportId], rebuilt from base64.
  Future<Result<List<int>>> fileBytes(String uid, String exportId);
}
