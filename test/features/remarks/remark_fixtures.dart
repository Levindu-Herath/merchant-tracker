import 'package:merchant_tracker/features/remarks/domain/remark.dart';

/// Order the remarks are on.
const testRemarkOrderId = 'CF0003086';

/// The signed-in merchant.
const testAuthor = RemarkAuthor(uid: 'uid-merchant', name: 'Iphone Store');

/// A remark at [day] December 2026, 20:28 Colombo (14:58 UTC).
Remark testRemark(
  String id, {
  int day = 8,
  List<String> tags = const [],
  int readBy = 1,
  bool pending = false,
}) => Remark(
  id: id,
  text: 'Stock sold out',
  tags: tags,
  authorUid: testAuthor.uid,
  authorName: 'Mr. John Deo',
  createdAt: pending ? null : DateTime.utc(2026, 12, day, 14, 58),
  readByCount: readBy,
);
