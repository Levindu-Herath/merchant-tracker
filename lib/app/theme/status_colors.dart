import 'package:flutter/painting.dart';

import 'colors.dart';

/// Colour families for status chips. Each order and invoice status maps to
/// one tone in its feature, so chips stay consistent across screens.
enum StatusTone {
  /// Not started or unknown.
  neutral,

  /// Confirmed or waiting on the next step.
  info,

  /// Moving through the network.
  progress,

  /// Delivered, paid, approved.
  success,

  /// Rescheduled, partially delivered, pending.
  warning,

  /// Failed or cancelled.
  danger,
}

/// Foreground and background colours for a [StatusTone].
abstract final class StatusColors {
  /// Text and icon colour for [tone].
  static Color foreground(StatusTone tone) => switch (tone) {
    StatusTone.neutral => AppColors.textSecondary,
    StatusTone.info => AppColors.primary,
    StatusTone.progress => AppColors.accent,
    StatusTone.success => AppColors.success,
    StatusTone.warning => AppColors.warning,
    StatusTone.danger => AppColors.error,
  };

  /// Chip fill for [tone]: the foreground at low opacity.
  static Color background(StatusTone tone) =>
      foreground(tone).withValues(alpha: 0.12);
}
