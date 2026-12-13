import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';

/// Who made a change: an initials avatar, then their name over their
/// role. The Figma shows photos; the API has no picture, so initials.
class ActorLine extends StatelessWidget {
  /// Creates the line.
  const ActorLine({super.key, required this.name, required this.role});

  /// e.g. "Demo Admin".
  final String name;

  /// e.g. "Super Admin".
  final String role;

  /// Up to two initials: "Demo Admin" becomes "DA".
  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = [for (final w in words.take(2)) w[0].toUpperCase()];
    return letters.isEmpty ? '?' : letters.join();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: AppSizes.actorAvatar,
          height: AppSizes.actorAvatar,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.idChip,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.accent,
              width: AppSizes.actorAvatarBorder,
            ),
          ),
          child: ExcludeSemantics(
            child: Text(initials(name), style: AppTextStyles.avatarInitials),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (name.isNotEmpty) Text(name, style: AppTextStyles.detailLine),
              if (role.isNotEmpty) Text(role, style: AppTextStyles.detailLine),
            ],
          ),
        ),
      ],
    );
  }
}
