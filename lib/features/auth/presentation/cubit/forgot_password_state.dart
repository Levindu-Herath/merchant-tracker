part of 'forgot_password_cubit.dart';

/// State of the Forgot password screen.
sealed class ForgotPasswordState extends Equatable {
  const ForgotPasswordState();

  @override
  List<Object?> get props => [];
}

/// The form is waiting for an email.
final class ForgotPasswordInitial extends ForgotPasswordState {
  /// Creates the state.
  const ForgotPasswordInitial();
}

/// The request is running.
final class ForgotPasswordLoading extends ForgotPasswordState {
  /// Creates the state.
  const ForgotPasswordLoading();
}

/// Done. Shows the neutral message whether or not the email has an account.
final class ForgotPasswordSent extends ForgotPasswordState {
  /// Creates the state.
  const ForgotPasswordSent();
}

/// The request could not be made, e.g. offline. Says nothing about the
/// account.
final class ForgotPasswordFailure extends ForgotPasswordState {
  /// Creates the state.
  const ForgotPasswordFailure(this.failure);

  /// What went wrong.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
