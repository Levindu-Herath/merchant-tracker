import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/auth/data/auth_repository_impl.dart';
import 'package:merchant_tracker/features/auth/domain/merchant_user.dart';
import 'package:merchant_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:merchant_tracker/features/notifications/domain/push_registry.dart';
import 'package:mocktail/mocktail.dart';

import '../../../notifications/notification_fixtures.dart';
import '../../auth_fixtures.dart';

const _login = LoginRequested(
  email: 'shop@example.com',
  password: 'pw',
  rememberMe: true,
);

void main() {
  late MockAuthRepository repo;
  late MockRememberMeStore rememberMe;
  late PushRegistry push;

  setUp(() {
    push = MockPushRegistry();
    when(() => push.unregister(any())).thenAnswer((_) async => const Ok(null));
    repo = MockAuthRepository();
    rememberMe = MockRememberMeStore();
    when(() => repo.signOut()).thenAnswer((_) async => const Ok<void>(null));
    when(() => rememberMe.isEnabled()).thenAnswer((_) async => true);
    when(() => rememberMe.setEnabled(any())).thenAnswer((_) async {});
    when(() => rememberMe.clear()).thenAnswer((_) async {});
  });

  AuthBloc build() =>
      AuthBloc(repository: repo, rememberMe: rememberMe, push: push);

  group('LoginRequested', () {
    blocTest<AuthBloc, AuthState>(
      'success authenticates and saves Remember Me',
      setUp: () => when(
        () => repo.signIn(
          email: any(named: 'email'),
          password: 'pw',
        ),
      ).thenAnswer((_) async => const Ok(testMerchant)),
      build: build,
      act: (bloc) => bloc.add(_login),
      expect: () => [const AuthInProgress(), const Authenticated(testMerchant)],
      verify: (_) => verify(() => rememberMe.setEnabled(true)).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'failure is unauthenticated with the failure',
      setUp: () => when(
        () => repo.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Err(InvalidCredentialsFailure())),
      build: build,
      act: (bloc) => bloc.add(_login),
      expect: () => [
        const AuthInProgress(),
        const Unauthenticated(InvalidCredentialsFailure()),
      ],
      verify: (_) => verifyNever(() => rememberMe.setEnabled(any())),
    );

    final pending = Completer<Result<MerchantUser>>();
    blocTest<AuthBloc, AuthState>(
      'a double tap sends one request',
      setUp: () => when(
        () => repo.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) => pending.future),
      build: build,
      act: (bloc) async {
        bloc
          ..add(_login)
          ..add(_login);
        await Future<void>.delayed(Duration.zero);
        pending.complete(const Ok(testMerchant));
      },
      expect: () => [const AuthInProgress(), const Authenticated(testMerchant)],
      verify: (_) => verify(
        () => repo.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'a non-merchant role is rejected',
      setUp: () => when(
        () => repo.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Err(NotMerchantFailure())),
      build: build,
      act: (bloc) => bloc.add(_login),
      expect: () => [
        const AuthInProgress(),
        const Unauthenticated(NotMerchantFailure()),
      ],
    );
  });

  group('LogoutRequested', () {
    blocTest<AuthBloc, AuthState>(
      'deletes the push token, then signs out and clears Remember Me',
      build: build,
      seed: () => const Authenticated(testMerchant),
      act: (bloc) => bloc.add(const LogoutRequested()),
      expect: () => [const Unauthenticated()],
      verify: (_) {
        // The token document can only be deleted while still signed in.
        verifyInOrder([
          () => push.unregister(testMerchant.uid),
          () => repo.signOut(),
          () => rememberMe.clear(),
        ]);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'still signs out when removing the token fails',
      setUp: () =>
          when(() => push.unregister(any()))
              .thenAnswer((_) async => const Err(NoConnectionFailure())),
      build: build,
      seed: () => const Authenticated(testMerchant),
      act: (bloc) => bloc.add(const LogoutRequested()),
      expect: () => [const Unauthenticated()],
      verify: (_) => verify(() => repo.signOut()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'without a session there is no token to remove',
      build: build,
      seed: () => const Unauthenticated(),
      act: (bloc) => bloc.add(const LogoutRequested()),
      // Already signed out, so the same state is not emitted again.
      expect: () => <AuthState>[],
      verify: (_) {
        verifyNever(() => push.unregister(any()));
        verify(() => repo.signOut()).called(1);
      },
    );
  });

  group('SessionExpired', () {
    blocTest<AuthBloc, AuthState>(
      'signs out with the session expired failure',
      build: build,
      seed: () => const Authenticated(testMerchant),
      act: (bloc) => bloc.add(const SessionExpired()),
      expect: () => [const Unauthenticated(SessionExpiredFailure())],
      verify: (_) => verify(() => repo.signOut()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'is ignored when already signed out',
      build: build,
      seed: () => const Unauthenticated(),
      act: (bloc) => bloc.add(const SessionExpired()),
      expect: () => <AuthState>[],
      verify: (_) => verifyNever(() => repo.signOut()),
    );
  });

  group('AuthStarted', () {
    blocTest<AuthBloc, AuthState>(
      'Remember Me off signs out the saved session',
      setUp: () {
        when(() => repo.hasSession).thenReturn(true);
        when(() => rememberMe.isEnabled()).thenAnswer((_) async => false);
      },
      build: build,
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const Unauthenticated()],
      verify: (_) {
        verify(() => repo.signOut()).called(1);
        verifyNever(() => repo.restoreSession());
      },
    );

    blocTest<AuthBloc, AuthState>(
      'no saved session is unauthenticated',
      setUp: () {
        when(() => repo.hasSession).thenReturn(false);
        when(() => repo.restoreSession())
            .thenAnswer((_) async => const Ok(null));
      },
      build: build,
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const Unauthenticated()],
    );

    // Offline cases run the real repository over a mocked Firebase source.
    group('offline restore', () {
      late MockAuthRemote remote;

      setUp(() => remote = MockAuthRemote());

      AuthBloc buildReal() => AuthBloc(
        repository: AuthRepositoryImpl(remote),
        rememberMe: rememberMe,
        push: push,
      );

      blocTest<AuthBloc, AuthState>(
        'with cached claims and profile is authenticated',
        setUp: () => stubOffline(remote, profileCached: true),
        build: buildReal,
        act: (bloc) => bloc.add(const AuthStarted()),
        expect: () => [const Authenticated(testMerchant)],
        verify: (_) => verifyNever(() => remote.signOut()),
      );

      blocTest<AuthBloc, AuthState>(
        'with nothing cached stays on splash; Retry online authenticates',
        setUp: () => stubOffline(remote, profileCached: false),
        build: buildReal,
        act: (bloc) async {
          bloc.add(const AuthStarted());
          await bloc.stream.firstWhere((s) => s is AuthOffline);
          stubOnline(remote); // connection is back
          bloc.add(const AuthStarted()); // Retry
        },
        expect: () => [
          const AuthOffline(OfflineFailure()),
          const AuthUnknown(),
          const Authenticated(testMerchant),
        ],
        verify: (_) => verifyNever(() => remote.signOut()),
      );
    });
  });
}
