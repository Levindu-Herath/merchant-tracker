import 'package:flutter_bloc/flutter_bloc.dart';

/// Where the user stands with the session, as far as routing is concerned.
enum SessionStatus {
  /// Still restoring the session: stay on the splash screen.
  unknown,

  /// No session: only login and forgot password are open.
  signedOut,

  /// Signed in: everything except login and forgot password.
  signedIn,
}

/// Temporary stand-in for `AuthBloc` so the router redirect can be wired and
/// tried now. Replaced by `AuthBloc` in the auth feature.
class SessionCubit extends Cubit<SessionStatus> {
  /// Starts in [SessionStatus.unknown].
  SessionCubit() : super(SessionStatus.unknown);

  /// Stub for restoring a session: always ends signed out.
  void started() => emit(SessionStatus.signedOut);

  /// Stub sign-in used by the placeholder login page.
  void signIn() => emit(SessionStatus.signedIn);

  /// Stub sign-out used by the drawer.
  void signOut() => emit(SessionStatus.signedOut);
}
