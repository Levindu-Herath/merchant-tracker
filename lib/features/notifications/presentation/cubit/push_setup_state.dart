part of 'push_setup_cubit.dart';

/// Where push setup is for the signed-in user.
sealed class PushSetupState extends Equatable {
  const PushSetupState();

  @override
  List<Object?> get props => [];
}

/// Signed out, or not started.
final class PushSetupIdle extends PushSetupState {
  /// Creates the state.
  const PushSetupIdle();
}

/// The one-time explanation should be on screen.
final class PushSetupExplaining extends PushSetupState {
  /// Creates the state.
  const PushSetupExplaining(this.uid);

  /// The signed-in user.
  final String uid;

  @override
  List<Object?> get props => [uid];
}

/// Asking for permission and registering the token.
final class PushSetupWorking extends PushSetupState {
  /// Creates the state.
  const PushSetupWorking(this.uid);

  /// The signed-in user.
  final String uid;

  @override
  List<Object?> get props => [uid];
}

/// Finished, whether or not push is available. Pending deep links open
/// from here.
final class PushSetupDone extends PushSetupState {
  /// Creates the state.
  const PushSetupDone(
    this.uid, {
    required this.permission,
    required this.availability,
  });

  /// The signed-in user.
  final String uid;

  /// The permission after asking.
  final PushPermission permission;

  /// Whether a token was saved.
  final PushAvailability availability;

  @override
  List<Object?> get props => [uid, permission, availability];
}
