import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/auth_repository.dart';
import '../domain/merchant_user.dart';
import 'auth_remote_data_source.dart';

/// [AuthRepository] over Firebase. Catches every exception and returns a
/// [Failure]; only merchant accounts get through.
class AuthRepositoryImpl implements AuthRepository {
  /// Creates the repository.
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Future<Result<MerchantUser>> signIn({
    required String email,
    required String password,
  }) async {
    final AuthAccount account;
    try {
      account = await _remote.signIn(email.trim(), password);
    } catch (e, s) {
      return _fail('signIn', e, s);
    }
    final result = await _loadMerchant(account, forceRefresh: true);
    // Never leave a half-signed-in session behind.
    if (result is Err<MerchantUser>) await _signOutQuietly();
    return result;
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _remote.signOut();
      return const Ok<void>(null);
    } catch (e, s) {
      return _fail('signOut', e, s);
    }
  }

  @override
  Future<Result<void>> sendPasswordReset(String email) async {
    try {
      await _remote.sendPasswordReset(email.trim());
      return const Ok<void>(null);
    } on FirebaseAuthException catch (e, s) {
      // Same answer for unknown emails, so accounts cannot be probed.
      if (e.code == 'user-not-found') return const Ok<void>(null);
      return _fail('sendPasswordReset', e, s);
    } catch (e, s) {
      return _fail('sendPasswordReset', e, s);
    }
  }

  @override
  Stream<MerchantUser?> authStateChanges() =>
      _remote.accountChanges().asyncMap((account) async {
        if (account == null) return null;
        final result = await _loadMerchant(account, forceRefresh: false);
        return switch (result) {
          Ok(:final value) => value,
          Err(:final failure) => await _rejectRestored(failure),
        };
      }).distinct();

  @override
  Future<Result<String?>> currentIdToken({bool forceRefresh = false}) async {
    try {
      return Ok(await _remote.idToken(forceRefresh: forceRefresh));
    } catch (e, s) {
      return _fail('currentIdToken', e, s);
    }
  }

  /// Reads claims and the profile for a signed-in [account] and builds the
  /// user. Returns [NotMerchantFailure] for any role other than merchant.
  Future<Result<MerchantUser>> _loadMerchant(
    AuthAccount account, {
    required bool forceRefresh,
  }) async {
    try {
      final claims = await _remote.claims(forceRefresh: forceRefresh);
      final role = UserRole.fromClaim(claims['role']);
      if (role != UserRole.merchant) {
        return const Err(NotMerchantFailure());
      }
      final merchantId = claims['merchantId'];
      if (merchantId is! String || merchantId.isEmpty) {
        return const Err(AccountNotSetUpFailure());
      }
      final profile = await _remote.fetchProfile(account.uid);
      if (profile == null) return const Err(AccountNotSetUpFailure());

      return Ok(
        MerchantUser(
          uid: account.uid,
          email: account.email ?? profile.email ?? '',
          name: profile.name,
          merchantId: merchantId,
          merchantCode: profile.merchantCode,
          logoUrl: profile.logoUrl,
          role: UserRole.merchant,
        ),
      );
    } catch (e, s) {
      return _fail('loadMerchant', e, s);
    }
  }

  /// A restored session that is not a usable merchant is signed out.
  /// Network trouble keeps the Firebase session so a later start can recover.
  Future<MerchantUser?> _rejectRestored(Failure failure) async {
    if (failure is NotMerchantFailure || failure is AccountNotSetUpFailure) {
      await _signOutQuietly();
    }
    return null;
  }

  Future<void> _signOutQuietly() async {
    try {
      await _remote.signOut();
    } catch (e, s) {
      AppLogger.error(
        'Auth: sign-out after rejection failed',
        error: e,
        stackTrace: s,
      );
    }
  }

  Err<T> _fail<T>(String operation, Object error, StackTrace stack) {
    AppLogger.error('Auth: $operation failed', error: error, stackTrace: stack);
    return Err(mapAuthError(error));
  }
}

/// Maps Firebase and parsing errors from the auth flow to a [Failure].
///
/// Every wrong-credential code gives the same failure, so the message never
/// reveals whether an email has an account.
Failure mapAuthError(Object error) => switch (error) {
  FirebaseAuthException(:final code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' ||
    'user-disabled' => const InvalidCredentialsFailure(),
    'too-many-requests' => const TooManyAttemptsFailure(),
    'network-request-failed' => const NoConnectionFailure(),
    'user-token-expired' ||
    'invalid-user-token' ||
    'requires-recent-login' ||
    'no-current-user' => const SessionExpiredFailure(),
    _ => const UnexpectedFailure(),
  },
  FirebaseException(:final code) => switch (code) {
    'unavailable' => const NoConnectionFailure(),
    'deadline-exceeded' => const TimeoutFailure(),
    'permission-denied' => const ForbiddenFailure(),
    _ => const UnexpectedFailure(),
  },
  FormatException() => const AccountNotSetUpFailure(),
  _ => Failure.fromException(error),
};
