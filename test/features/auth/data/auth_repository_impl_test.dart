import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/auth/data/auth_remote_data_source.dart';
import 'package:merchant_tracker/features/auth/data/auth_repository_impl.dart';
import 'package:merchant_tracker/features/auth/data/merchant_profile_dto.dart';
import 'package:merchant_tracker/features/auth/domain/merchant_user.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements AuthRemoteDataSource {}

const _account = (uid: 'uid-1', email: 'shop@example.com');
const _merchantClaims = <String, Object?>{
  'role': 'merchant',
  'merchantId': 'MC-0002',
};
const _profile = MerchantProfileDto(
  name: 'Iphone Store',
  merchantCode: 'MC-0002',
  email: 'shop@example.com',
);
const _merchant = MerchantUser(
  uid: 'uid-1',
  email: 'shop@example.com',
  name: 'Iphone Store',
  merchantId: 'MC-0002',
  merchantCode: 'MC-0002',
  logoUrl: null,
  role: UserRole.merchant,
);

FirebaseAuthException _authError(String code) =>
    FirebaseAuthException(code: code);

Failure? _failureOf<T>(Result<T> r) => switch (r) {
  Ok() => null,
  Err(:final failure) => failure,
};

void main() {
  late _MockRemote remote;
  late AuthRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = AuthRepositoryImpl(remote);
    when(() => remote.signOut()).thenAnswer((_) async {});
  });

  void stubHappyPath({Map<String, Object?> claims = _merchantClaims}) {
    when(() => remote.signIn(any(), any())).thenAnswer((_) async => _account);
    when(() => remote.claims(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => claims);
    when(() => remote.fetchProfile(any())).thenAnswer((_) async => _profile);
  }

  group('signIn', () {
    test(
      'merchant gets a MerchantUser built from claims and profile',
      () async {
        stubHappyPath();

        final result = await repo.signIn(
          email: ' shop@example.com ',
          password: 'pw',
        );

        expect(result, isA<Ok<MerchantUser>>());
        expect((result as Ok<MerchantUser>).value, _merchant);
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
        when(() => remote.signIn(any(), any())).thenThrow(_authError(code));

        final failure = _failureOf(
          await repo.signIn(email: 'a', password: 'b'),
        );

        expect(failure, const InvalidCredentialsFailure());
        expect(failure!.message, 'Invalid email or password.');
      });
    }

    test('too-many-requests gets its own failure', () async {
      when(() => remote.signIn(any(), any()))
          .thenThrow(_authError('too-many-requests'));

      expect(
        _failureOf(await repo.signIn(email: 'a', password: 'b')),
        const TooManyAttemptsFailure(),
      );
    });

    test('network-request-failed gives the offline failure', () async {
      when(() => remote.signIn(any(), any()))
          .thenThrow(_authError('network-request-failed'));

      expect(
        _failureOf(await repo.signIn(email: 'a', password: 'b')),
        const NoConnectionFailure(),
      );
    });

    test('an unknown error never leaks its text', () async {
      when(() => remote.signIn(any(), any())).thenThrow(StateError('boom'));

      final failure = _failureOf(await repo.signIn(email: 'a', password: 'b'));

      expect(failure, const UnexpectedFailure());
      expect(failure!.message, isNot(contains('boom')));
    });

    test('admin role is signed out with the merchant-only failure', () async {
      stubHappyPath(claims: {'role': 'admin'});

      final failure = _failureOf(await repo.signIn(email: 'a', password: 'b'));

      expect(failure, const NotMerchantFailure());
      expect(failure!.message, 'This app is for merchant accounts.');
      verify(() => remote.signOut()).called(1);
      verifyNever(() => remote.fetchProfile(any()));
    });

    test('missing role claim is treated as not a merchant', () async {
      stubHappyPath(claims: const {});

      expect(
        _failureOf(await repo.signIn(email: 'a', password: 'b')),
        const NotMerchantFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });

    test('merchant without merchantId claim is not set up', () async {
      stubHappyPath(claims: {'role': 'merchant'});

      expect(
        _failureOf(await repo.signIn(email: 'a', password: 'b')),
        const AccountNotSetUpFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });

    test('missing users doc is not set up and signs out', () async {
      stubHappyPath();
      when(() => remote.fetchProfile(any())).thenAnswer((_) async => null);

      expect(
        _failureOf(await repo.signIn(email: 'a', password: 'b')),
        const AccountNotSetUpFailure(),
      );
      verify(() => remote.signOut()).called(1);
    });

    test('Firestore unavailable while loading the profile signs out', () async {
      stubHappyPath();
      when(() => remote.fetchProfile(any())).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      expect(
        _failureOf(await repo.signIn(email: 'a', password: 'b')),
        const NoConnectionFailure(),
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
          .thenThrow(_authError('user-not-found'));

      expect(await repo.sendPasswordReset('a@b.com'), isA<Ok<void>>());
    });

    test('network error gives the offline failure', () async {
      when(() => remote.sendPasswordReset(any()))
          .thenThrow(_authError('network-request-failed'));

      expect(
        _failureOf(await repo.sendPasswordReset('a@b.com')),
        const NoConnectionFailure(),
      );
    });
  });

  group('authStateChanges', () {
    test('emits null when signed out and the merchant when signed in', () {
      stubHappyPath();
      when(() => remote.accountChanges())
          .thenAnswer((_) => Stream.fromIterable([null, _account]));

      expect(repo.authStateChanges(), emitsInOrder([null, _merchant]));
    });

    test('a restored admin session emits null and is signed out', () async {
      stubHappyPath(claims: {'role': 'admin'});
      when(() => remote.accountChanges())
          .thenAnswer((_) => Stream.value(_account));

      await expectLater(repo.authStateChanges(), emits(null));
      verify(() => remote.signOut()).called(1);
    });

    test('offline restore emits null but keeps the session', () async {
      when(() => remote.accountChanges())
          .thenAnswer((_) => Stream.value(_account));
      when(() => remote.claims(forceRefresh: any(named: 'forceRefresh')))
          .thenThrow(_authError('network-request-failed'));

      await expectLater(repo.authStateChanges(), emits(null));
      verifyNever(() => remote.signOut());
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
          .thenThrow(_authError('user-token-expired'));

      expect(
        _failureOf(await repo.currentIdToken(forceRefresh: true)),
        const SessionExpiredFailure(),
      );
    });
  });

  group('signOut', () {
    test('maps errors', () async {
      when(() => remote.signOut())
          .thenThrow(_authError('network-request-failed'));

      expect(_failureOf(await repo.signOut()), const NoConnectionFailure());
    });
  });
}
