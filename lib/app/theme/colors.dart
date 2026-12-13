import 'package:flutter/painting.dart';

/// Brand and neutral colours. The only place hex values live.
///
/// From Figma: primary, gradient, accent, background, surface and the two
/// text colours (`Shade / 700`, `Text/400`). The rest are neutral support
/// colours until they are read from the frames.
abstract final class AppColors {
  /// Brand blue: app bars, primary buttons, headings.
  static const primary = Color(0xFF033D8C);

  /// Light end of the brand gradient.
  static const primaryLight = Color(0xFF0598D1);

  /// Links and highlights.
  static const accent = Color(0xFF1E73BE);

  /// Screen background.
  static const background = Color(0xFFF9FCFE);

  /// Cards, inputs and sheets.
  static const surface = Color(0xFFFFFFFF);

  /// Main text (Figma `Shade / 700`).
  static const textPrimary = Color(0xFF2E3A59);

  /// Secondary text (Figma `Text/400`).
  static const textSecondary = Color(0xFF5D6470);

  /// Text on primary or gradient backgrounds.
  static const onPrimary = Color(0xFFFFFFFF);

  /// Input borders and dividers.
  static const border = Color(0xFFE2E8F0);

  /// Plain black text, as on the Forgot password card.
  static const ink = Color(0xFF000000);

  /// Placeholder text in login fields (Figma `#7C7070` at 50%).
  static const hint = Color(0x807C7070);

  /// Underline under login fields (black at 60%).
  static const underline = Color(0x99000000);

  /// Field icons and the Remember Me label (Figma `#666666`).
  static const muted = Color(0xFF666666);

  /// "Forgot password?" and other inline links (Figma `#7294EB`).
  static const link = Color(0xFF7294EB);

  /// The LOGO wordmark (Figma `#16487D`).
  static const logo = Color(0xFF16487D);

  /// Soft purple-blue glow under gradient buttons (Figma drop shadow).
  static const buttonShadow = Color(0x947E72F2);

  /// Errors and destructive actions.
  static const error = Color(0xFFD64545);

  /// Positive outcomes.
  static const success = Color(0xFF1F9D55);

  /// Attention needed.
  static const warning = Color(0xFFE08A00);
}

/// Gradients used on headers and highlight cards.
abstract final class AppGradients {
  /// Brand gradient from [AppColors.primary] to [AppColors.primaryLight].
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.primaryLight],
  );

  /// Log In and Submit buttons: light at the top to brand blue at the
  /// bottom, slightly tilted, as in the Figma button.
  static const button = LinearGradient(
    begin: Alignment(0.05, -1),
    end: Alignment(-0.05, 1),
    colors: [AppColors.primaryLight, AppColors.primary],
  );
}
