part of 'auth_bloc.dart';

/// Inputs to [AuthBloc].
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// App start, and Retry on the offline splash: restore the saved session.
final class AuthStarted extends AuthEvent {
  /// Creates the event.
  const AuthStarted();
}

/// The login form was submitted. Extra taps while it runs are dropped.
final class LoginRequested extends AuthEvent {
  /// Creates the event.
  const LoginRequested({
    required this.email,
    required this.password,
    required this.rememberMe,
  });

  /// Entered email.
  final String email;

  /// Entered password.
  final String password;

  /// Whether to keep the session on the next app start.
  final bool rememberMe;

  // The password is left out of props so it never shows in logs or diffs.
  @override
  List<Object?> get props => [email, rememberMe];
}

/// The user chose Log out.
final class LogoutRequested extends AuthEvent {
  /// Creates the event.
  const LogoutRequested();
}

/// The API returned 401 even after a token refresh.
final class SessionExpired extends AuthEvent {
  /// Creates the event.
  const SessionExpired();
}
