import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../cubit/status_stats_cubit.dart';

/// Shimmer in the shape of six collapsed Status Statistics rows.
class StatusRowsSkeleton extends StatelessWidget {
  /// Creates the skeleton.
  const StatusRowsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Column(
        children: [
          for (var i = 0; i < StatusStatsCubit.collapsedCount; i++) ...[
            const SkeletonCard(
              height: AppSizes.statusRowHeight,
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.statusRowInset,
              ),
              child: Row(
                children: [
                  ShimmerBox(height: AppSizes.statusCircle, circle: true),
                  SizedBox(width: AppSpacing.lg),
                  ShimmerBox(width: 140, height: 14),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.statusRowGap),
          ],
        ],
      ),
    );
  }
}
