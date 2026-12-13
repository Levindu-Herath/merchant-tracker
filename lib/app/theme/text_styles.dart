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

  /// App bar title on the Dashboard: Inter Bold 20, black.
  static const pageTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// Dashboard card headings and the Status Statistics title: Inter
  /// Medium 16, black.
  static const sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
  );

  /// Orders Statistics numbers: Inter ExtraBold 24.
  static const statValueLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  /// Finance Statistics numbers: Inter ExtraBold 20.
  static const statValue = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  /// Labels under the Dashboard numbers: Inter Medium 16, #6C6868.
  static const statLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.statLabel,
  );

  /// "show details": Inter Medium 16, #6ACCF5.
  static const detailsLink = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.detailsLink,
  );

  /// "see more": Inter Medium 16, #68B6EF.
  static const seeMore = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.seeMore,
  );

  /// Status Statistics rows: SemiBold 14, line 18, #606060. Figma uses
  /// Montserrat here; the app keeps Inter throughout.
  static const row = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 18 / 14,
    color: AppColors.rowText,
  );

  /// "Powered by curfox.lk": Inter Bold 11, #979797.
  static const footer = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.footer,
  );

  /// My Orders app bar title: Inter Medium 18, black.
  static const pageTitleMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
  );

  /// Smaller tile numbers on My Orders: Inter ExtraBold 18.
  static const statValueSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  /// My Orders tile labels: Inter Medium 16, #7C7070.
  static const tileLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 18 / 16,
    color: AppColors.tileLabel,
  );

  /// "View Order Details": Inter Medium 16, grey.
  static const sheetTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.rowText,
  );

  /// Timeline headings such as "Merchant Details": Inter Regular 16.
  static const detailHeading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );

  /// Lines under a timeline heading: Inter Regular 13, line 21.
  static const detailLine = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 21 / 13,
    color: AppColors.ink,
  );

  /// The order ID chip: Inter Medium 16.
  static const idChip = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
  );

  /// Activity tab labels: Inter Regular 13, black, selected or not.
  static const tabLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );

  /// Initials in an actor avatar: Inter SemiBold 12.
  static const avatarInitials = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );
}
