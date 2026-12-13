/// Form validators. Each returns an error message, or null when valid.
abstract final class Validators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  /// Required, and shaped like an email address.
  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email.';
    if (!_email.hasMatch(text)) return 'Enter a valid email address.';
    return null;
  }

  /// Required. Strength rules belong to sign-up, which this app does not have.
  static String? password(String? value) =>
      (value == null || value.isEmpty) ? 'Enter your password.' : null;
}
