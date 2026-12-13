import 'package:flutter/painting.dart';

import 'colors.dart';

/// Text styles. Inter is bundled in assets/fonts; sizes, weights and
/// letter spacing for the auth screens come from the Figma frames.
abstract final class AppTextStyles {
  /// Font family used everywhere.
  static const fontFamily = 'Inter';

  /// Large numbers on stat cards.
  static const display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// Screen and section titles.
  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Card titles and list row headings.
  static const subtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Body text.
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Secondary and helper text.
  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Chips and small labels.
  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  /// Buttons: Inter Medium 16 (Figma "Log In", "Submit").
  static const button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.25,
    height: 1.5,
  );

  /// Login field text and Remember Me: Inter Medium 16, -0.25.
  static const field = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.25,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  /// Inline links such as "Forgot password?": Inter Medium 16.
  static const link = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.link,
  );

  /// The LOGO wordmark: Inter Bold 16, +0.5.
  static const logo = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
    height: 1.5,
    color: AppColors.logo,
  );

  /// Card heading, e.g. "Forgot password?": Inter SemiBold 16.
  static const cardTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.25,
    height: 1.5,
    color: AppColors.ink,
  );

  /// Small card text and field labels: Inter Regular 12.
  static const small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.25,
    height: 2,
    color: AppColors.ink,
  );

  /// Form error messages under a form.
  static const error = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.error,
  );
}
