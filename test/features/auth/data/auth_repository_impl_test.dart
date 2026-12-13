import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/auth/data/auth_repository_impl.dart';
import 'package:merchant_tracker/features/auth/domain/merchant_user.dart';
import 'package:mocktail/mocktail.dart';

import '../auth_fixtures.dart';

void main() {
  late MockAuthRemote remote;
  late AuthRepositoryImpl repo;

  setUp(() {
    remote = MockAuthRemote();
    repo = AuthRepositoryImpl(remote);
    when(() => remote.signOut()).thenAnswer((_) async {});
  });

  group('signIn', () {
    test(
      'merchant gets a MerchantUser built from claims and profile',
      () async {
        stubOnline(remote);

        final result = await repo.signIn(
          email: ' shop@example.com ',
          password: 'pw',
        );

        expect((result as Ok<MerchantUser>).value, testMerchant);
        verify(() => remote.signIn('shop@example.com', 'pw')).called(1);
        verify(() => remote.claims(forceRefresh: true)).called(1);
        verifyNever(() => remote.signOut());
      },
    );

    for (final code in [
      'invalid-credential',
      'wrong-password',
      'user-not-found',
    ]) {
      test('$code gives the generic invalid credentials failure', () async {
        when(() => remote.signIn(any(), any())).thenThrow(authError(code));

        final failure = failureOf(await repo.signIn(email: 'a', password: 'b'));

        expect(failure, const InvalidCredentialsFailure());
        expect(failure!.message, 'Invalid email or password.');
      });
    }

    test('too-many-requests gets its own failure', () async {
      when(() => remote.signIn(any(), any()))
          .thenThrow(authError('too-many-requests'));

      expect(
        failureOf(await repo.signIn(email: 'a', password: 'b')),
        const TooManyAttemptsFailure(),
      );
    });

    test('network-request-failed gives the offline failure', () async {
      when(() => remote.signIn(any(), any()))
          .thenThrow(authError('network-request-failed'));

      expect(
        failureOf(await repo.signIn(email: 'a', password: 'b')),
        const NoConnectionFailure(),
      );
    });

    test('an unknown error never leaks its text', () async {
      when(() => remote.signIn(any(), any())).thenThrow(StateError('boom'));

      final failure = failureOf(await repo.signIn(email: 'a', password: 'b'));

      expect(failure, const UnexpectedFailure());
      expect(failure!.message, isNot(contains('boom')));
    });

    test('admin role is signed out with the merchant-only failure', () async {
      stubOnline(remote, claims: {'role': 'admin'});

      final failure = failureOf(await repo.signIn(email: 'a', password: 'b'));

      expect(failure, const NotMerchantFailure());
      expect(failure!.message, 'This app is for merchant accounts.');
      verify(() => remote.signOut()).called(1);
      verifyNever(
        () => remote.fetchProfile(any(), fromCache: any(named: 'fromCache')),
      );
    });

    test('missing role claim is treated as not a merchant', () async {
      stubOnline(remote, claims: const {});

      expect(
        failureOf(await repo.signIn(email: 'a', password: 'b')),
        const NotMerchantFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });

    test('merchant without merchantId claim is not set up', () async {
      stubOnline(remote, claims: {'role': 'merchant'});

      expect(
        failureOf(await repo.signIn(email: 'a', password: 'b')),
        const AccountNotSetUpFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });

    test('missing users doc is not set up and signs out', () async {
      stubOnline(remote);
      when(() => remote.fetchProfile(any(), fromCache: any(named: 'fromCache')))
          .thenAnswer((_) async => null);

      expect(
        failureOf(await repo.signIn(email: 'a', password: 'b')),
        const AccountNotSetUpFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });

    test('Firestore unavailable while loading the profile signs out', () async {
      stubOnline(remote);
      when(() => remote.fetchProfile(any(), fromCache: any(named: 'fromCache')))
          .thenThrow(firestoreUnavailable());

      expect(
        failureOf(await repo.signIn(email: 'a', password: 'b')),
        const NoConnectionFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });
  });

  group('restoreSession', () {
    test('signed out gives null', () async {
      when(() => remote.currentAccount()).thenReturn(null);

      final result = await repo.restoreSession();

      expect((result as Ok<MerchantUser?>).value, isNull);
      expect(repo.hasSession, isFalse);
    });

    test('online uses the cached token and the server profile', () async {
      stubOnline(remote);

      final result = await repo.restoreSession();

      expect((result as Ok<MerchantUser?>).value, testMerchant);
      verify(() => remote.claims(forceRefresh: false)).called(1);
      verify(() => remote.fetchProfile('uid-1', fromCache: false)).called(1);
    });

    test('offline with a cached profile restores the user', () async {
      stubOffline(remote, profileCached: true);

      final result = await repo.restoreSession();

      expect((result as Ok<MerchantUser?>).value, testMerchant);
      verify(() => remote.fetchProfile('uid-1', fromCache: true)).called(1);
      verifyNever(() => remote.claims(forceRefresh: true));
      verifyNever(() => remote.signOut());
    });

    test('offline with nothing cached keeps the session', () async {
      stubOffline(remote, profileCached: false);

      expect(failureOf(await repo.restoreSession()), const OfflineFailure());
      verifyNever(() => remote.signOut());
    });

    test('offline with an expired token keeps the session', () async {
      stubOnline(remote);
      when(() => remote.claims(forceRefresh: any(named: 'forceRefresh')))
          .thenThrow(authError('network-request-failed'));

      expect(failureOf(await repo.restoreSession()), const OfflineFailure());
      verifyNever(() => remote.signOut());
    });

    test('a restored admin session is signed out', () async {
      stubOnline(remote, claims: {'role': 'admin'});

      expect(
        failureOf(await repo.restoreSession()),
        const NotMerchantFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });

    test('a revoked session is signed out', () async {
      stubOnline(remote);
      when(() => remote.claims(forceRefresh: any(named: 'forceRefresh')))
          .thenThrow(authError('user-token-expired'));

      expect(
        failureOf(await repo.restoreSession()),
        const SessionExpiredFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });
  });

  group('sendPasswordReset', () {
    test('succeeds', () async {
      when(() => remote.sendPasswordReset(any())).thenAnswer((_) async {});

      expect(await repo.sendPasswordReset('a@b.com'), isA<Ok<void>>());
    });

    test('unknown email still succeeds', () async {
      when(() => remote.sendPasswordReset(any()))
          .thenThrow(authError('user-not-found'));

      expect(await repo.sendPasswordReset('a@b.com'), isA<Ok<void>>());
    });

    test('network error gives the offline failure', () async {
      when(() => remote.sendPasswordReset(any()))
          .thenThrow(authError('network-request-failed'));

      expect(
        failureOf(await repo.sendPasswordReset('a@b.com')),
        const NoConnectionFailure(),
      );
    });
  });

  group('currentIdToken', () {
    test('returns the token', () async {
      when(() => remote.idToken(forceRefresh: true))
          .thenAnswer((_) async => 'token');

      final result = await repo.currentIdToken(forceRefresh: true);

      expect((result as Ok<String?>).value, 'token');
    });

    test('returns null when signed out', () async {
      when(() => remote.idToken(forceRefresh: false))
          .thenAnswer((_) async => null);

      expect((await repo.currentIdToken() as Ok<String?>).value, isNull);
    });

    test('expired user token gives session expired', () async {
      when(() => remote.idToken(forceRefresh: true))
          .thenThrow(authError('user-token-expired'));

      expect(
        failureOf(await repo.currentIdToken(forceRefresh: true)),
        const SessionExpiredFailure(),
      );
    });
  });

  test('signOut maps errors', () async {
    when(() => remote.signOut()).thenThrow(authError('network-request-failed'));

    expect(failureOf(await repo.signOut()), const NoConnectionFailure());
  });
}
