import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/auth/presentation/cubit/forgot_password_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_fixtures.dart';

void main() {
  late MockAuthRepository repo;

  setUp(() => repo = MockAuthRepository());

  void stubReset(Result<void> result) =>
      when(() => repo.sendPasswordReset(any())).thenAnswer((_) async => result);

  blocTest<ForgotPasswordCubit, ForgotPasswordState>(
    'success shows the neutral sent message',
    setUp: () => stubReset(const Ok<void>(null)),
    build: () => ForgotPasswordCubit(repo),
    act: (cubit) => cubit.submit(' shop@example.com '),
    expect: () => [const ForgotPasswordLoading(), const ForgotPasswordSent()],
    verify: (_) =>
        verify(() => repo.sendPasswordReset('shop@example.com')).called(1),
  );

  for (final failure in const <Failure>[
    InvalidCredentialsFailure(),
    UnexpectedFailure(),
    ForbiddenFailure(),
  ]) {
    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      '${failure.runtimeType} still shows the sent message',
      setUp: () => stubReset(Err<void>(failure)),
      build: () => ForgotPasswordCubit(repo),
      act: (cubit) => cubit.submit('nobody@example.com'),
      expect: () => [const ForgotPasswordLoading(), const ForgotPasswordSent()],
    );
  }

  for (final failure in const <Failure>[
    NoConnectionFailure(),
    TimeoutFailure(),
    TooManyAttemptsFailure(),
  ]) {
    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      '${failure.runtimeType} is shown, as it reveals nothing',
      setUp: () => stubReset(Err<void>(failure)),
      build: () => ForgotPasswordCubit(repo),
      act: (cubit) => cubit.submit('shop@example.com'),
      expect: () => [
        const ForgotPasswordLoading(),
        ForgotPasswordFailure(failure),
      ],
    );
  }

  final pending = Completer<Result<void>>();
  blocTest<ForgotPasswordCubit, ForgotPasswordState>(
    'a second submit while sending is ignored',
    setUp: () =>
        when(() => repo.sendPasswordReset(any()))
            .thenAnswer((_) => pending.future),
    build: () => ForgotPasswordCubit(repo),
    act: (cubit) async {
      unawaited(cubit.submit('shop@example.com'));
      unawaited(cubit.submit('shop@example.com'));
      pending.complete(const Ok<void>(null));
    },
    expect: () => [const ForgotPasswordLoading(), const ForgotPasswordSent()],
    verify: (_) => verify(() => repo.sendPasswordReset(any())).called(1),
  );

  test('the sent message is the agreed wording', () {
    expect(
      ForgotPasswordCubit.sentMessage,
      'If an account exists for this email, we sent a reset link.',
    );
  });

  test('closing during the request does not emit after close', () async {
    final reply = Completer<Result<void>>();
    when(() => repo.sendPasswordReset(any())).thenAnswer((_) => reply.future);
    final cubit = ForgotPasswordCubit(repo);

    final submitting = cubit.submit('shop@example.com');
    await cubit.close();
    reply.complete(const Ok<void>(null));

    await expectLater(submitting, completes);
    expect(cubit.state, const ForgotPasswordLoading());
  });
}
