import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../orders/presentation/widgets/order_status_style.dart';
import '../../domain/app_notification.dart';

/// One inbox row: unread dot, title, status chip, time.
class NotificationTile extends StatelessWidget {
  /// Creates the row.
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  /// The notification shown.
  final AppNotification notification;

  /// Marks it read and opens the order.
  final VoidCallback onTap;

  /// Key of the unread dot, for tests.
  static Key unreadDotKey(String id) => Key('notification_unread_$id');

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final status = n.toStatus;
    // The body is the status label, which the chip already shows.
    final showBody = n.body.isNotEmpty && n.body != status.label;
    return Semantics(
      label: n.read ? null : 'Unread',
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.panel),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.panel),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: AppSpacing.lg,
                  child: n.read
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Container(
                            key: unreadDotKey(n.id),
                            width: AppSpacing.sm,
                            height: AppSpacing.sm,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        style: n.read
                            ? AppTextStyles.row
                            : AppTextStyles.row.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                      ),
                      if (showBody) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(n.body, style: AppTextStyles.caption),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Flexible(
                            child: StatusChip(
                              label: status.label,
                              tone: status.tone,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            Formatters.colomboDateTime(n.createdAt),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
