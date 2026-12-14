import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/auth_repository.dart';

part 'forgot_password_state.dart';

/// Sends the password reset email.
///
/// To stop emails being probed, any answer that could depend on the account
/// ends in [ForgotPasswordSent]. Only failures that say nothing about the
/// account (offline, timeout, too many attempts) are shown as errors.
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  /// Creates the cubit.
  ForgotPasswordCubit(this._repository) : super(const ForgotPasswordInitial());

  final AuthRepository _repository;

  /// The message shown after every submission that reaches Firebase.
  static const sentMessage =
      'If an account exists for this email, we sent a reset link.';

  /// Requests the reset email for [email]. Ignored while a request runs.
  Future<void> submit(String email) async {
    if (state is ForgotPasswordLoading) return;
    emit(const ForgotPasswordLoading());
    final result = await _repository.sendPasswordReset(email.trim());
    if (isClosed) return;
    emit(switch (result) {
      Ok() => const ForgotPasswordSent(),
      Err(:final failure) when _isSafeToShow(failure) => ForgotPasswordFailure(
        failure,
      ),
      Err() => const ForgotPasswordSent(),
    });
  }

  static bool _isSafeToShow(Failure f) =>
      f is NoConnectionFailure ||
      f is TimeoutFailure ||
      f is TooManyAttemptsFailure;
}
