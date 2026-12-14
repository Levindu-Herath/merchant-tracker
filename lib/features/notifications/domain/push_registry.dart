import '../../../core/error/result.dart';

/// Whether this device may show notifications.
enum PushPermission {
  /// Allowed, fully or provisionally (iOS quiet delivery).
  granted,

  /// Turned off by the user; only the system settings can turn it back on.
  denied,

  /// Not asked yet.
  notDetermined,
}

/// Whether this device can receive pushes at all.
enum PushAvailability {
  /// A token is saved for this user.
  available,

  /// No token: iOS without an APNs key, or no Play services. Live updates
  /// still arrive through Firestore.
  unavailable,
}

/// This device's push permission and its FCM token under
/// `users/{uid}/fcmTokens/{token}`.
abstract interface class PushRegistry {
  /// The current permission, without asking.
  Future<PushPermission> permission();

  /// Asks for permission (Android 13+ and iOS). Returns the answer, or the
  /// earlier one if the system will not ask again.
  Future<PushPermission> requestPermission();

  /// Saves this device's token for [uid] and follows token refreshes.
  /// Never throws.
  Future<PushAvailability> register(String uid);

  /// Deletes this device's token document and the token itself. Call
  /// before signing out, while the rules still let the user delete it.
  Future<Result<void>> unregister(String uid);
}
