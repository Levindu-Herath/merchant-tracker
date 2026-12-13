part of 'auth_bloc.dart';

/// Session state for the whole app. The router redirects on it.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Restoring the session at start: stay on the splash screen.
final class AuthUnknown extends AuthState {
  /// Creates the state.
  const AuthUnknown();
}

/// A login request is running.
final class AuthInProgress extends AuthState {
  /// Creates the state.
  const AuthInProgress();
}

/// Signed in as a merchant.
final class Authenticated extends AuthState {
  /// Creates the state.
  const Authenticated(this.user);

  /// The signed-in merchant.
  final MerchantUser user;

  @override
  List<Object?> get props => [user];
}

/// Signed out. [failure] explains why, when there is something to show.
final class Unauthenticated extends AuthState {
  /// Creates the state.
  const Unauthenticated([this.failure]);

  /// Why the user is signed out, e.g. wrong password or session expired.
  final Failure? failure;

  @override
  List<Object?> get props => [failure];
}

/// A saved session exists but could not be checked, usually offline.
/// The splash screen shows [failure] with Retry; it never goes to Login.
final class AuthOffline extends AuthState {
  /// Creates the state.
  const AuthOffline(this.failure);

  /// What to show, normally [OfflineFailure].
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
