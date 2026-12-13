import 'package:equatable/equatable.dart';

/// The fixed tags a merchant can put on a remark.
enum RemarkTag {
  /// About when the parcel should arrive.
  deliveryTime('delivery-time', 'Delivery time'),

  /// About the delivery address.
  address('address', 'Address'),

  /// About COD or payment.
  payment('payment', 'Payment'),

  /// About stock for the order.
  stock('stock', 'Stock'),

  /// Handle with care.
  fragile('fragile', 'Fragile'),

  /// Call the customer before delivering.
  callFirst('call-first', 'Call first');

  const RemarkTag(this.code, this.label);

  /// Stored value, e.g. `delivery-time`.
  final String code;

  /// Text on the chip.
  final String label;

  /// The tag for [code], or null for a code outside the fixed set.
  static RemarkTag? fromCode(String code) {
    for (final tag in values) {
      if (tag.code == code) return tag;
    }
    return null;
  }

  /// Chip text for any stored code: the label for a known tag, else the
  /// code itself, so older or admin-written tags still show.
  static String labelFor(String code) => fromCode(code)?.label ?? code;
}

/// A General Remark on an order, from `orders/{id}/remarks`.
class Remark extends Equatable {
  /// Creates a remark.
  const Remark({
    required this.id,
    required this.text,
    required this.tags,
    required this.authorUid,
    required this.authorName,
    required this.createdAt,
    required this.readByCount,
  });

  /// Firestore document ID.
  final String id;

  /// The remark, 1 to 500 characters.
  final String text;

  /// Tag codes, e.g. `fragile`. Empty for "No Specified Tags".
  final List<String> tags;

  /// Who wrote it.
  final String authorUid;

  /// Their name as shown, e.g. the merchant's business name.
  final String authorName;

  /// When the server stored it (UTC), or null while a new remark is still
  /// on its way to the server.
  final DateTime? createdAt;

  /// How many people have read it.
  final int readByCount;

  /// Whether the server has not confirmed it yet.
  bool get isPending => createdAt == null;

  @override
  List<Object?> get props => [
    id,
    text,
    tags,
    authorUid,
    authorName,
    createdAt,
    readByCount,
  ];
}

/// Who is adding a remark: the signed-in merchant.
class RemarkAuthor extends Equatable {
  /// Creates an author.
  const RemarkAuthor({required this.uid, required this.name});

  /// Firebase Auth user ID; the rules require it to be the caller's.
  final String uid;

  /// Shown as "Remarked By".
  final String name;

  @override
  List<Object?> get props => [uid, name];
}

/// Rules for remark text, the same as the Firestore rules.
abstract final class RemarkText {
  /// Longest remark allowed.
  static const maxLength = 500;

  /// Why [text] cannot be saved, or null if it can. Checks the trimmed
  /// text, which is what gets saved.
  static String? validate(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'Write a remark first.';
    if (trimmed.length > maxLength) {
      return 'Keep it to $maxLength characters or fewer.';
    }
    return null;
  }
}

/// How an added remark was saved.
enum RemarkWrite {
  /// The server has it.
  saved,

  /// Offline: saved on the phone, sent when back online.
  queued,
}
