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
  bool get hasSession => _remote.currentAccount() != null;

  @override
  Future<Result<MerchantUser?>> restoreSession() async {
    final account = _remote.currentAccount();
    if (account == null) return const Ok(null);

    final online = await _loadMerchant(account, forceRefresh: false);
    final Failure failure;
    switch (online) {
      case Ok(:final value):
        return Ok(value);
      case Err(failure: final f):
        failure = f;
    }

    if (_endsSession(failure)) {
      await _signOutQuietly();
      return Err(failure);
    }
    if (failure is! NoConnectionFailure && failure is! TimeoutFailure) {
      return Err(failure);
    }

    // Offline: try the cached token claims and the cached profile.
    final cached = await _loadMerchant(
      account,
      forceRefresh: false,
      profileFromCache: true,
    );
    switch (cached) {
      case Ok(:final value):
        return Ok(value);
      case Err(failure: NotMerchantFailure()):
        // The cached claims say so; that is final even offline.
        await _signOutQuietly();
        return const Err(NotMerchantFailure());
      case Err():
        return const Err(OfflineFailure());
    }
  }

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
  Future<Result<String?>> currentIdToken({bool forceRefresh = false}) async {
    try {
      return Ok(await _remote.idToken(forceRefresh: forceRefresh));
    } catch (e, s) {
      return _fail('currentIdToken', e, s);
    }
  }

  /// Failures that mean this session can never become a usable merchant.
  static bool _endsSession(Failure f) =>
      f is NotMerchantFailure ||
      f is AccountNotSetUpFailure ||
      f is SessionExpiredFailure ||
      f is ForbiddenFailure;

  /// Reads claims and the profile for a signed-in [account] and builds the
  /// user. Returns [NotMerchantFailure] for any role other than merchant.
  Future<Result<MerchantUser>> _loadMerchant(
    AuthAccount account, {
    required bool forceRefresh,
    bool profileFromCache = false,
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
      final profile = await _remote.fetchProfile(
        account.uid,
        fromCache: profileFromCache,
      );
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
