import 'package:equatable/equatable.dart';

/// What an account may do. Read from the `role` custom claim on the ID token.
enum UserRole {
  /// A courier merchant: the only role this app accepts.
  merchant,

  /// A courier admin: uses Postman and the status function, not this app.
  admin;

  /// Parses a claim value. Returns null for anything unknown.
  static UserRole? fromClaim(Object? value) => switch (value) {
    'merchant' => UserRole.merchant,
    'admin' => UserRole.admin,
    _ => null,
  };
}

/// The signed-in merchant.
class MerchantUser extends Equatable {
  /// Creates a merchant user.
  const MerchantUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.merchantId,
    required this.merchantCode,
    required this.logoUrl,
    required this.role,
  });

  /// Firebase Auth user ID.
  final String uid;

  /// Sign-in email.
  final String email;

  /// Business name shown in the app, e.g. "Iphone Store".
  final String name;

  /// Merchant the account belongs to, from the `merchantId` claim.
  final String merchantId;

  /// Merchant code shown in the UI, e.g. "MC-0002".
  final String merchantCode;

  /// Merchant logo, or null to show initials.
  final String? logoUrl;

  /// Account role, from the `role` claim.
  final UserRole role;

  @override
  List<Object?> get props => [
    uid,
    email,
    name,
    merchantId,
    merchantCode,
    logoUrl,
    role,
  ];
}
