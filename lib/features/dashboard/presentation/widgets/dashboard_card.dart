import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';

/// A white card with a centred heading, as used for Orders Statistics and
/// Finance Statistics (radius 8, soft shadow).
class DashboardCard extends StatelessWidget {
  /// Creates a card titled [title] around [child].
  const DashboardCard({super.key, required this.title, required this.child});

  /// Heading, e.g. "Orders Statistics".
  final String title;

  /// The stats.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.sectionTitle),
          ),
          const SizedBox(height: AppSpacing.xl),
          child,
        ],
      ),
    );
  }
}

/// Two stats side by side, each taking half the width.
class StatPair extends StatelessWidget {
  /// Lays out [left] and [right].
  const StatPair({super.key, required this.left, required this.right});

  /// Left stat.
  final Widget left;

  /// Right stat.
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: right),
      ],
    );
  }
}
