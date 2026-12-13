import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';

/// A card with a label and a big value, as on the Dashboard.
///
/// Set [highlighted] for the brand-gradient variant.
class StatCard extends StatelessWidget {
  /// Creates a stat card.
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.caption,
    this.highlighted = false,
    this.onTap,
  });

  /// What the number means, e.g. "Total orders".
  final String label;

  /// The formatted value, e.g. "3.1k" or "LKR 250.00".
  final String value;

  /// Optional leading icon.
  final IconData? icon;

  /// Optional small line under the value.
  final String? caption;

  /// Uses the brand gradient and white text when true.
  final bool highlighted;

  /// Called when the card is tapped. The card is not tappable when null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted
        ? AppColors.onPrimary
        : AppColors.textPrimary;
    final muted = highlighted ? AppColors.onPrimary : AppColors.textSecondary;
    final radius = BorderRadius.circular(AppRadii.card);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: highlighted ? null : AppColors.surface,
          gradient: highlighted ? AppGradients.primary : null,
          borderRadius: radius,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: muted),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: Text(
                        label,
                        style: AppTextStyles.caption.copyWith(color: muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  value,
                  style: AppTextStyles.display.copyWith(color: foreground),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                ),
                if (caption != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    caption!,
                    style: AppTextStyles.caption.copyWith(color: muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
