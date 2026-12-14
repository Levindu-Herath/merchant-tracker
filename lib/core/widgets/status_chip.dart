import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/status_colors.dart';
import '../../app/theme/text_styles.dart';

/// A pill showing a status label in its tone's colours.
class StatusChip extends StatelessWidget {
  /// Creates a status chip.
  const StatusChip({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  /// The status text, e.g. "Out for delivery".
  final String label;

  /// Which colour family to use.
  final StatusTone tone;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = StatusColors.foreground(tone);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: StatusColors.background(tone),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSizes.chipIcon, color: color),
            const SizedBox(width: AppSpacing.xs),
          ],
          // Shortens rather than overflows in a narrow space.
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.label.copyWith(color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
