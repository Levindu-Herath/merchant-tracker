import 'package:flutter/material.dart';

import 'colors.dart';
import 'text_styles.dart';

/// Corner radii from the Figma frames.
abstract final class AppRadii {
  /// Text fields.
  static const double input = 8;

  /// Buttons.
  static const double button = 8;

  /// Cards and sheets.
  static const double card = 16;

  /// Dashboard stat cards and Status Statistics rows (Figma 8).
  static const double panel = 8;

  /// Status chips (pill).
  static const double chip = 100;
}

/// Spacing scale, in logical pixels.
abstract final class AppSpacing {
  /// 4
  static const double xs = 4;

  /// 8
  static const double sm = 8;

  /// 12
  static const double md = 12;

  /// 16, the default screen padding.
  static const double lg = 16;

  /// 24
  static const double xl = 24;

  /// 32
  static const double xxl = 32;

  /// 48
  static const double xxxl = 48;
}

/// Fixed sizes taken from the Figma frames.
abstract final class AppSizes {
  /// Log In and Submit buttons.
  static const double buttonHeight = 45;

  /// Width of the login form fields and button.
  static const double authFormWidth = 305;

  /// Width of the Forgot password email field.
  static const double forgotFieldWidth = 276;

  /// Leading icons in login fields.
  static const double fieldIcon = 24;

  /// Logo on the login screen.
  static const double logo = 72;

  /// Logo on the Flutter splash, the same size as the native splash.
  static const double splashLogo = 128;

  /// Small icons inline with text, e.g. in form errors.
  static const double inlineIcon = 20;

  /// Delivery illustration on the login screen.
  static const Size loginIllustration = Size(248, 227);

  /// Spinner inside a button.
  static const double buttonSpinner = 20;

  /// Figma image icons on the Dashboard stats.
  static const double statIcon = 45;

  /// Icon on the Status Statistics card and the expanded row tiles.
  static const double tileIcon = 50;

  /// Coloured circle behind a status icon.
  static const double statusCircle = 40;

  /// Icon inside the status circle.
  static const double statusGlyph = 22;

  /// Collapsed Status Statistics row.
  static const double statusRowHeight = 57;

  /// "No of Orders" and "Delivery Charge" tiles.
  static const double statusTileHeight = 104;

  /// Content width on wide screens, so cards keep the phone proportions.
  static const double maxContentWidth = 480;

  /// Dashboard cards: 15 from the sides, 19 below the app bar.
  static const dashboardPadding = EdgeInsets.fromLTRB(15, 19, 15, 0);

  /// Inside the Status Statistics card on the Dashboard.
  static const statusCardPadding = EdgeInsets.fromLTRB(33, 8, 24, 8);

  /// Status Statistics rows: 17 from the sides.
  static const statusListPadding = EdgeInsets.fromLTRB(17, 4, 17, 0);

  /// The Status Statistics card on the Dashboard.
  static const double statusCardHeight = 66;

  /// My Orders tiles: 144 square in the Figma frame.
  static const double orderTile = 144;

  /// Icon on the first-row My Orders tiles.
  static const double orderTileHeroIcon = 60;

  /// Icon on the other My Orders tiles.
  static const double orderTileIcon = 54;

  /// My Orders grid: 28 from the sides, 24 below the app bar.
  static const orderGridPadding = EdgeInsets.fromLTRB(28, 24, 28, 24);

  /// Gap between My Orders columns.
  static const double orderGridColumnGap = 31;

  /// Gap between My Orders rows.
  static const double orderGridRowGap = 22;

  /// Space between Status Statistics rows.
  static const double statusRowGap = 10;

  /// Left and right inset inside a status row.
  static const double statusRowInset = 10;

  /// Left and right inset of the tiles in an open status row.
  static const double statusTileInset = 13;

  /// Order list rows: 57 in Merchant Orders 3, taller here for the
  /// customer name under the ID.
  static const double orderRowHeight = 64;

  /// Space between order list rows.
  static const double orderRowGap = 8;

  /// Sides of the order list, header and search box (18 in the frame).
  static const double orderListInset = 18;

  /// Order details sheet margins, below the app bar.
  static const detailsSheetMargin = EdgeInsets.fromLTRB(12, 8, 12, 24);

  /// Width of the timeline column on the details sheet.
  static const double timelineGutter = 44;

  /// Timeline dot diameter.
  static const double timelineDot = 14;

  /// Timeline line width.
  static const double timelineLine = 2;

  /// The receipt illustration beside the order ID.
  static const double orderIllustration = 72;

  /// Actor avatar on the history and invoice timelines.
  static const double actorAvatar = 34;

  /// Border of the actor avatar.
  static const double actorAvatarBorder = 2;

  /// Height of the activity tab indicator.
  static const double tabIndicator = 3;

  /// Activity tab content: room above the first step, and at the bottom
  /// for the Add remark button.
  static const activityListPadding = EdgeInsets.fromLTRB(0, 40, 16, 96);

  /// Remark label column ("Remarked By"), so every colon lines up.
  static const double remarkLabelWidth = 100;

  /// Remark colon column.
  static const double remarkColonWidth = 20;

  /// Space between remark rows.
  static const double remarkRowGap = 6;

  /// Tracking map pins: store, hubs, customer.
  static const double mapPin = 36;

  /// Tracking map rider marker.
  static const double riderMarker = 40;

  /// Tracking route line width.
  static const double routeWidth = 5;

  /// Dash and gap of the route still to travel.
  static const routeDash = <double>[10, 8];

  /// Tracking sheet heights, as fractions of the screen.
  static const double trackingSheetMin = 0.18;

  /// Tracking sheet height when the screen opens.
  static const double trackingSheetInitial = 0.34;

  /// Tracking sheet fully dragged up.
  static const double trackingSheetMax = 0.85;

  /// Room around the route when the camera fits it.
  static const double mapFitPadding = 48;

  /// The grab handle on bottom sheets.
  static const Size sheetHandle = Size(40, 4);

  /// Icon above the message on empty and error views.
  static const double stateIcon = 56;

  /// Width of the Retry button on error views.
  static const double stateButtonWidth = 160;

  /// Icon inside a status chip.
  static const double chipIcon = 14;

  /// Gap after the last app bar action.
  static const double appBarEndGap = 4;

  /// Hairline gap between two text lines in a row.
  static const double lineGap = 2;
}

/// Durations of small UI animations.
abstract final class AppDurations {
  /// Expanding or collapsing a row.
  static const expand = Duration(milliseconds: 200);
}

/// Box decorations shared by cards across screens.
abstract final class AppDecorations {
  /// White card with the Figma card shadow. [radius] defaults to the panel
  /// radius used by list rows.
  static BoxDecoration card({double radius = AppRadii.panel}) => BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: AppShadows.card,
  );
}

/// Shadows from the Figma frames.
abstract final class AppShadows {
  /// Cards on the Dashboard and Status Statistics: (0, 4), blur 4, 10%.
  static const card = [
    BoxShadow(color: AppColors.cardShadow, offset: Offset(0, 4), blurRadius: 4),
  ];

  /// Glow under the gradient buttons: offset (-1, 1), blur 8.
  static const button = [
    BoxShadow(
      color: AppColors.buttonShadow,
      offset: Offset(-1, 1),
      blurRadius: 8,
    ),
  ];
}

/// Input decorations that differ from the default boxed field.
abstract final class AppInputs {
  /// White rounded search box above a list, with a search icon and an
  /// optional clear button.
  static InputDecoration search({required String hint, Widget? suffix}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
      suffixIcon: suffix,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
    );
  }

  /// Underlined field with a leading icon, as on Login 12 and the Forgot
  /// password card.
  static InputDecoration underline({
    required String hint,
    IconData? icon,
    Widget? suffix,
  }) {
    const line = UnderlineInputBorder(
      borderSide: BorderSide(color: AppColors.underline),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.field.copyWith(color: AppColors.hint),
      filled: false,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      prefixIcon: icon == null
          ? null
          : Icon(icon, size: AppSizes.fieldIcon, color: AppColors.muted),
      prefixIconConstraints: const BoxConstraints(
        minWidth: AppSizes.fieldIcon + AppSpacing.md,
      ),
      suffixIcon: suffix,
      border: line,
      enabledBorder: line,
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.accent, width: 1.5),
      ),
      errorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}

/// Builds the app's [ThemeData].
abstract final class AppTheme {
  /// The light theme. The app has no dark theme.
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.accent,
      onSecondary: AppColors.onPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
      borderSide: const BorderSide(color: AppColors.border),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.button),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        headlineSmall: AppTextStyles.display,
        titleLarge: AppTextStyles.title,
        titleMedium: AppTextStyles.subtitle,
        bodyMedium: AppTextStyles.body,
        bodySmall: AppTextStyles.caption,
        labelLarge: AppTextStyles.button,
        labelMedium: AppTextStyles.label,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: AppTextStyles.caption,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size.fromHeight(48),
          shape: buttonShape,
          textStyle: AppTextStyles.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(48),
          shape: buttonShape,
          side: const BorderSide(color: AppColors.primary),
          textStyle: AppTextStyles.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border),
    );
  }
}
