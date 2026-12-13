import 'package:flutter/painting.dart';

import 'colors.dart';

/// Text styles. Sizes are provisional until the Figma font and sizes are
/// read from the frames; the font files will be bundled as assets then.
abstract final class AppTextStyles {
  /// Large numbers on stat cards.
  static const display = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// Screen and section titles.
  static const title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Card titles and list row headings.
  static const subtitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Body text.
  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Secondary and helper text.
  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Chips and small labels.
  static const label = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

  /// Buttons.
  static const button = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
}
