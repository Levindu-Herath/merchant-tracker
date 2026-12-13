/// The `users/{uid}` Firestore document, as written by the seed script.
///
/// Role and merchant ID are read from token claims instead, because the
/// security rules trust the claims; the document supplies display fields.
class MerchantProfileDto {
  /// Creates the DTO.
  const MerchantProfileDto({
    required this.name,
    required this.merchantCode,
    this.email,
    this.logoUrl,
  });

  /// Parses the document data. Throws [FormatException] when `name` or
  /// `merchantCode` is missing or not a non-empty string.
  factory MerchantProfileDto.fromMap(Map<String, dynamic> map) {
    String required(String key) {
      final value = map[key];
      if (value is String && value.isNotEmpty) return value;
      throw FormatException('users doc: "$key" missing or invalid');
    }

    String? optional(String key) {
      final value = map[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    return MerchantProfileDto(
      name: required('name'),
      merchantCode: required('merchantCode'),
      email: optional('email'),
      logoUrl: optional('logoUrl'),
    );
  }

  /// Business name.
  final String name;

  /// Merchant code, e.g. "MC-0002".
  final String merchantCode;

  /// Email copy on the profile. The Auth email is preferred.
  final String? email;

  /// Logo URL, or null.
  final String? logoUrl;
}
