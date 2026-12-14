import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/widgets/timeline_tile.dart';
import '../../../orders/domain/order_status.dart';
import '../../../orders/presentation/widgets/order_status_style.dart';
import '../../domain/route_geometry.dart';
import '../../domain/tracking.dart';
import 'tracking_map.dart';

/// The draggable sheet over the map: status, rider, ETA and checkpoints.
class TrackingSheet extends StatelessWidget {
  /// Creates the sheet.
  const TrackingSheet({
    super.key,
    required this.tracking,
    required this.status,
    required this.now,
  });

  /// The tracking data.
  final Tracking tracking;

  /// The order's live status.
  final OrderStatus status;

  /// The current time, for "today" in the ETA.
  final DateTime now;

  /// Key of the ETA line, for tests.
  static const etaKey = Key('tracking_eta');

  @override
  Widget build(BuildContext context) {
    final eta = tracking.eta;
    final rider = tracking.riderName;
    final simulated = riderMotionFor(status) == RiderMotion.moving;
    return DraggableScrollableSheet(
      minChildSize: AppSizes.trackingSheetMin,
      initialChildSize: AppSizes.trackingSheetInitial,
      maxChildSize: AppSizes.trackingSheetMax,
      snap: true,
      builder: (context, controller) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.card),
          ),
          boxShadow: AppShadows.card,
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            Center(
              child: Container(
                width: AppSizes.sheetHandle.width,
                height: AppSizes.sheetHandle.height,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(
                label: status.label,
                tone: status.tone,
                icon: status.icon,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (rider != null)
              _Line(icon: Icons.two_wheeler, text: 'Rider: $rider'),
            if (eta != null)
              _Line(
                key: etaKey,
                icon: Icons.schedule,
                text:
                    'Arrives around '
                    '${Formatters.colomboArrival(eta, now: now)}',
              ),
            if (simulated)
              const _Line(
                icon: Icons.info_outline,
                text: TrackingMap.simulatedLabel,
                muted: true,
              ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Checkpoints', style: AppTextStyles.detailHeading),
            const SizedBox(height: AppSpacing.md),
            for (final (i, checkpoint) in tracking.checkpoints.indexed)
              TimelineTile(
                isLast: i == tracking.checkpoints.length - 1,
                gap: AppSpacing.xl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(checkpoint.label, style: AppTextStyles.detailLine),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      Formatters.colomboDateTime(checkpoint.at),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.icon,
    required this.text,
    this.muted = false,
  });

  final IconData icon;
  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(
            icon,
            size: AppSizes.inlineIcon,
            color: muted ? AppColors.textSecondary : AppColors.textPrimary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: muted ? AppTextStyles.caption : AppTextStyles.body,
            ),
          ),
        ],
      ),
    );
  }
}
