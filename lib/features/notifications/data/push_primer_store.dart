import 'package:shared_preferences/shared_preferences.dart';

import '../domain/push_primer.dart';

/// [PushPrimer] in shared preferences, so the explanation shows once per
/// install, not once per login.
class PushPrimerStore implements PushPrimer {
  /// Creates the store over [prefs].
  PushPrimerStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _key = 'push_primer_shown';

  @override
  Future<bool> wasShown() async => await _prefs.getBool(_key) ?? false;

  @override
  Future<void> markShown() => _prefs.setBool(_key, true);
}
