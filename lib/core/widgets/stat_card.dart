import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';

/// One figure on the Dashboard: an image icon, a big value and a grey
/// label under it, as in the Orders and Finance Statistics cards.
class StatCard extends StatelessWidget {
  /// Creates a stat.
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.image,
    this.icon,
    this.large = false,
    this.onTap,
  });

  /// What the number means, e.g. "Orders Count".
  final String label;

  /// The formatted value, e.g. "3.1k".
  final String value;

  /// Asset path of the image icon from the design.
  final String? image;

  /// Material icon, used when there is no [image].
  final IconData? icon;

  /// ExtraBold 24 (Orders Statistics) instead of 20 (Finance Statistics).
  final bool large;

  /// Called when tapped. Not tappable when null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final leading = image != null
        ? Image.asset(
            image!,
            width: AppSizes.statIcon,
            height: AppSizes.statIcon,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          )
        : icon != null
        ? Icon(icon, size: AppSizes.statIcon, color: AppColors.primary)
        : null;

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[leading, const SizedBox(width: AppSpacing.md)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.sm),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: large
                      ? AppTextStyles.statValueLarge
                      : AppTextStyles.statValue,
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(label, style: AppTextStyles.statLabel),
            ],
          ),
        ),
      ],
    );

    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      button: onTap != null,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadii.panel),
              child: content,
            ),
    );
  }
}
