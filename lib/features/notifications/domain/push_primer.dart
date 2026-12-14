/// Remembers whether the "why we ask" explanation was shown, so it shows
/// once per install.
abstract interface class PushPrimer {
  /// Whether the explanation was already shown.
  Future<bool> wasShown();

  /// Records that it was shown.
  Future<void> markShown();
}
