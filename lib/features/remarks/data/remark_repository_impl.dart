import 'dart:async';

import '../../../core/error/firebase_failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/remark.dart';
import '../domain/remark_repository.dart';
import 'remark_data_source.dart';

/// [RemarkRepository] over Firestore. Never throws.
class RemarkRepositoryImpl implements RemarkRepository {
  /// Creates the repository. A write the server has not confirmed within
  /// [writeTimeout] is reported as [RemarkWrite.queued].
  RemarkRepositoryImpl(
    this._source, {
    this.writeTimeout = const Duration(seconds: 10),
  });

  final RemarkDataSource _source;

  /// How long to wait for the server before calling a write queued.
  final Duration writeTimeout;

  @override
  Stream<Result<List<Remark>>> watchRemarks(String orderId) => _source
      .watchRemarks(orderId)
      .transform(
        StreamTransformer.fromHandlers(
          handleData: (remarks, sink) => sink.add(Ok(remarks)),
          handleError: (error, stack, sink) {
            _log('watchRemarks', error, stack);
            sink.add(Err(firestoreFailure(error)));
          },
        ),
      );

  @override
  Future<Result<RemarkWrite>> addRemark(
    String orderId, {
    required String text,
    required List<RemarkTag> tags,
    required RemarkAuthor author,
  }) async {
    try {
      await _source
          .addRemark(orderId, text: text, tags: tags, author: author)
          .timeout(writeTimeout);
      return const Ok(RemarkWrite.saved);
    } on TimeoutException {
      // Offline, Firestore keeps the write on the phone and sends it later;
      // the remark is already in the list. Waiting longer would leave the
      // spinner up, and saving again would add it twice.
      return const Ok(RemarkWrite.queued);
    } catch (error, stack) {
      _log('addRemark', error, stack);
      return Err(firestoreFailure(error));
    }
  }

  void _log(String op, Object error, StackTrace stack) => AppLogger.error(
    'Remarks $op failed',
    error: error,
    stackTrace: stack,
    name: 'remarks',
  );
}
