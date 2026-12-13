import '../../../core/error/result.dart';
import 'merchant_user.dart';

/// Sign-in, sign-out and session access. Never throws: every call returns a
/// [Result] whose failure carries a message safe to show.
abstract interface class AuthRepository {
  /// Whether Firebase holds a session on this device, verified or not.
  bool get hasSession;

  /// Restores the saved session at app start.
  ///
  /// - `Ok(null)`: signed out.
  /// - `Ok(user)`: verified online, or offline from cached claims and profile.
  /// - `Err(OfflineFailure)`: offline with nothing cached. The session is
  ///   kept, so a retry can succeed.
  /// - Any other `Err`: if the account is not a usable merchant it has been
  ///   signed out ([hasSession] is false); otherwise the session is kept.
  Future<Result<MerchantUser?>> restoreSession();

  /// Signs in with email and password, then checks the account is a merchant
  /// and loads its profile. On any failure the account is signed out again.
  Future<Result<MerchantUser>> signIn({
    required String email,
    required String password,
  });

  /// Signs out of Firebase on this device.
  Future<Result<void>> signOut();

  /// Asks Firebase to email a reset link. Succeeds whether or not the email
  /// has an account, so the screen cannot reveal which emails exist.
  Future<Result<void>> sendPasswordReset(String email);

  /// The current Firebase ID token, or null when signed out.
  /// [forceRefresh] fetches a new token instead of the cached one.
  Future<Result<String?>> currentIdToken({bool forceRefresh = false});
}
