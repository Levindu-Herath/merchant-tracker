import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';

/// One square tile on My Orders: an icon, the count and the status name.
///
/// [hero] tiles (the first row in the Figma frame) put a bigger icon beside
/// a bigger number. The number is one line and scales down instead of
/// wrapping, so "3.1k" never breaks as it does in the frame.
class OrderCountTile extends StatelessWidget {
  /// Creates a tile.
  const OrderCountTile({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
    required this.onTap,
    this.hero = false,
  });

  /// Status name, such as "Draft".
  final String label;

  /// Formatted count, such as "3.1k".
  final String count;

  /// Image or glyph above (or beside) the count.
  final Widget icon;

  /// Opens the list for this status.
  final VoidCallback onTap;

  /// First-row layout: icon beside a 24-point number.
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.card);
    final number = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        count,
        maxLines: 1,
        softWrap: false,
        style: hero
            ? AppTextStyles.statValueLarge
            : AppTextStyles.statValueSmall,
      ),
    );
    final name = Text(
      label,
      style: AppTextStyles.tileLabel,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );

    return Semantics(
      button: true,
      label: '$label: $count orders',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.surface,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: hero
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            icon,
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(child: number),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        name,
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Shrinks before anything overflows, e.g. with
                        // large system text.
                        Flexible(child: FittedBox(child: icon)),
                        const SizedBox(height: AppSpacing.xs),
                        number,
                        name,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
