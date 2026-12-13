import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'shimmer_box.dart';
import 'timeline_tile.dart';

/// Loading placeholder for a timeline tab: a few shimmering steps.
class TimelineSkeleton extends StatelessWidget {
  /// Creates the skeleton.
  const TimelineSkeleton({super.key, this.steps = 3});

  /// How many steps to show.
  final int steps;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSizes.activityListPadding,
        children: [
          for (var i = 0; i < steps; i++)
            TimelineTile(
              isLast: i == steps - 1,
              child: const AppShimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 150, height: 14),
                    SizedBox(height: AppSpacing.sm),
                    ShimmerBox(width: 220, height: 12),
                    SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        ShimmerBox(
                          width: AppSizes.actorAvatar,
                          height: AppSizes.actorAvatar,
                          circle: true,
                        ),
                        SizedBox(width: AppSpacing.md),
                        ShimmerBox(width: 90, height: 12),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
