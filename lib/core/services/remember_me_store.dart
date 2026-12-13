import 'package:shared_preferences/shared_preferences.dart';

/// Stores the login screen's Remember Me choice.
///
/// Off by default: without it the session is signed out on the next start,
/// which protects merchants on shared phones.
class RememberMeStore {
  /// Creates the store over [prefs].
  RememberMeStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _key = 'remember_me';

  /// Whether the user ticked Remember Me at their last sign-in.
  Future<bool> isEnabled() async => await _prefs.getBool(_key) ?? false;

  /// Saves the choice.
  Future<void> setEnabled(bool value) => _prefs.setBool(_key, value);

  /// Forgets the choice, e.g. on logout.
  Future<void> clear() => _prefs.remove(_key);
}
