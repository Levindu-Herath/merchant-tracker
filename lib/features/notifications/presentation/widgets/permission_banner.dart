import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';

/// Shown on Notifications when the user has turned notifications off.
class PermissionBanner extends StatelessWidget {
  /// Creates the banner.
  const PermissionBanner({super.key, required this.onOpenSettings});

  /// Opens this app's notification settings.
  final VoidCallback onOpenSettings;

  /// Key of the Open settings button, for tests.
  static const openSettingsKey = Key('notifications_open_settings');

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.orderListInset,
        AppSizes.orderListInset,
        AppSizes.orderListInset,
        0,
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        border: Border.all(color: AppColors.warning),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_off_outlined,
            color: AppColors.warning,
          ),
          const SizedBox(width: AppSpacing.md),
          const Expanded(
            child: Text(
              'Turn on notifications to hear about status changes.',
              style: AppTextStyles.body,
            ),
          ),
          TextButton(
            key: openSettingsKey,
            onPressed: onOpenSettings,
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
  }
}
