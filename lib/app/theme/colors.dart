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
  /// Labels under the Dashboard numbers (Figma #6C6868).
  static const statLabel = Color(0xFF6C6868);

  /// Labels on the My Orders tiles (Figma #7C7070).
  static const tileLabel = Color(0xFF7C7070);

  /// Status Statistics row text (Figma #606060).
  static const rowText = Color(0xFF606060);

  /// "show details" on the Dashboard (Figma #6ACCF5).
  static const detailsLink = Color(0xFF6ACCF5);

  /// "see more" on Status Statistics (Figma #68B6EF).
  static const seeMore = Color(0xFF68B6EF);

  /// "Powered by" footer (Figma #979797).
  static const footer = Color(0xFF979797);

  /// "No of Orders" tile (Figma #ECF7FE).
  static const tileOrders = Color(0xFFECF7FE);

  /// "Delivery Charge" tile: #65C0FC at 12% (Figma #65C0FC1F).
  static const tileCharge = Color(0x1F65C0FC);

  /// Card shadow: black at 10% (Figma #0000001A).
  static const cardShadow = Color(0x1A000000);

  /// Shimmer base and highlight while loading.
  static const shimmerBase = Color(0xFFE8EDF3);

  /// Shimmer highlight.
  static const shimmerHighlight = Color(0xFFF7F9FC);

  /// Dims the screen behind the order details sheet.
  static const scrim = Color(0x66708090);

  /// Order details timeline line and dots.
  static const timeline = Color(0xFF4DC0EB);

  /// Background of the order ID chip on the details sheet.
  static const idChip = Color(0xFFF3F6FD);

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

/// Circle colours behind the order status icons on Status Statistics.
/// Purple, orange, green, red, teal and blue are from the Figma frame; the
/// rest fill in statuses the frame does not show.
abstract final class StatusCircleColors {
  /// Pickup rider assigned (Figma #7E72F2).
  static const purple = Color(0xFF7E72F2);

  /// Picked up (Figma #FF9F43).
  static const orange = Color(0xFFFF9F43);

  /// Confirmed (Figma #28C76F).
  static const green = Color(0xFF28C76F);

  /// Cancelled (Figma #EA5455).
  static const red = Color(0xFFEA5455);

  /// Delivered (Figma #72F2E3).
  static const teal = Color(0xFF72F2E3);

  /// Partially delivered (Figma #0598D1).
  static const blue = Color(0xFF0598D1);

  /// Draft and unknown.
  static const grey = Color(0xFFA8AAAE);

  /// Received at a warehouse.
  static const cyan = Color(0xFF00CFE8);

  /// In transit.
  static const indigo = Color(0xFF4B6CEB);

  /// Out for delivery.
  static const amber = Color(0xFFF5B400);

  /// Failed to deliver.
  static const crimson = Color(0xFFC0392B);

  /// Rescheduled.
  static const pink = Color(0xFFE056A0);
}
