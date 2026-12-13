import '../../../core/error/result.dart';
import 'merchant_user.dart';

/// Sign-in, sign-out and session access. Never throws: every call returns a
/// [Result] whose failure carries a message safe to show.
abstract interface class AuthRepository {
  /// Signs in with email and password, then checks the account is a merchant
  /// and loads its profile. A non-merchant account is signed out again.
  Future<Result<MerchantUser>> signIn({
    required String email,
    required String password,
  });

  /// Signs out of Firebase on this device.
  Future<Result<void>> signOut();

  /// Asks Firebase to email a reset link. Succeeds whether or not the email
  /// has an account, so the screen cannot reveal which emails exist.
  Future<Result<void>> sendPasswordReset(String email);

  /// The current merchant, re-emitted on every sign-in and sign-out.
  /// Emits null when signed out or when the account is not a usable merchant.
  Stream<MerchantUser?> authStateChanges();

  /// The current Firebase ID token, or null when signed out.
  /// [forceRefresh] fetches a new token instead of the cached one.
  Future<Result<String?>> currentIdToken({bool forceRefresh = false});
}
