import '../../../core/error/result.dart';
import 'remark.dart';

/// General Remarks of an order, from Firestore.
abstract interface class RemarkRepository {
  /// Remarks of order [orderId], newest first, with ones still being sent
  /// at the top. Errors arrive as [Err] items.
  Stream<Result<List<Remark>>> watchRemarks(String orderId);

  /// Adds a remark by [author]. [text] must already be valid (see
  /// [RemarkText.validate]); it is saved trimmed.
  Future<Result<RemarkWrite>> addRemark(
    String orderId, {
    required String text,
    required List<RemarkTag> tags,
    required RemarkAuthor author,
  });
}
