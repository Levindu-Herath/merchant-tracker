import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/remember_me_store.dart';
import '../../../../core/utils/logger.dart';
import '../../../notifications/domain/push_registry.dart';
import '../../domain/auth_repository.dart';
import '../../domain/merchant_user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// App-wide session: restore at start, login, logout and session expiry.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// Creates the bloc. Add [AuthStarted] to restore the saved session.
  ///
  /// [push] removes this device's FCM token on logout.
  AuthBloc({
    required this._repository,
    required this._rememberMe,
    required this._push,
  }) : super(const AuthUnknown()) {
    on<AuthStarted>(_onStarted, transformer: droppable());
    on<LoginRequested>(_onLoginRequested, transformer: droppable());
    on<LogoutRequested>(_onLogoutRequested, transformer: droppable());
    on<SessionExpired>(_onSessionExpired, transformer: droppable());
  }

  final AuthRepository _repository;
  final RememberMeStore _rememberMe;
  final PushRegistry _push;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    // Back to the splash spinner, e.g. after Retry on the offline screen.
    if (state is! AuthUnknown) emit(const AuthUnknown());

    if (_repository.hasSession && !await _rememberMe.isEnabled()) {
      // Remember Me was off at the last login: start signed out.
      await _repository.signOut();
      emit(const Unauthenticated());
      return;
    }

    final result = await _repository.restoreSession();
    emit(switch (result) {
      Ok(value: final MerchantUser user) => Authenticated(user),
      Ok() => const Unauthenticated(),
      // Login only once Firebase has no session; otherwise wait and retry.
      Err(:final failure) when !_repository.hasSession => Unauthenticated(
        failure,
      ),
      Err(:final failure) => AuthOffline(failure),
    });
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthInProgress());
    final result = await _repository.signIn(
      email: event.email,
      password: event.password,
    );
    switch (result) {
      case Ok(value: final user):
        await _rememberMe.setEnabled(event.rememberMe);
        emit(Authenticated(user));
      case Err(:final failure):
        emit(Unauthenticated(failure));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Delete this device's token while still signed in: the rules only let
    // the owner delete it. A failure must not keep the user signed in.
    if (state case Authenticated(:final user)) {
      if (await _push.unregister(user.uid) case Err(:final failure)) {
        AppLogger.error(
          'Removing the push token on logout failed: ${failure.runtimeType}',
        );
      }
    }
    await _repository.signOut();
    await _rememberMe.clear();
    // Screen Cubits are factories, so dropping the user drops their state.
    emit(const Unauthenticated());
  }

  Future<void> _onSessionExpired(
    SessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    // Several requests can fail at once; act on the first only.
    if (state is! Authenticated) return;
    await _repository.signOut();
    emit(const Unauthenticated(SessionExpiredFailure()));
  }
}
