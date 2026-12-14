import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';

/// Runs one shimmer sweep across all the [ShimmerBox]es in [child].
class AppShimmer extends StatelessWidget {
  /// Wraps a loading skeleton.
  const AppShimmer({super.key, required this.child});

  /// The skeleton, built from [ShimmerBox]es.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHighlight,
      child: child,
    );
  }
}

/// A grey block in a loading skeleton.
class ShimmerBox extends StatelessWidget {
  /// Creates a block. Leave [width] null to fill the row.
  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 6,
    this.circle = false,
  });

  /// Width, or null to expand.
  final double? width;

  /// Height.
  final double height;

  /// Corner radius when not a [circle].
  final double radius;

  /// Draws a circle of diameter [height] instead.
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.shimmerBase,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// A white card in a loading skeleton, with a shimmer over [child].
class SkeletonCard extends StatelessWidget {
  /// Creates a card of [height] (null to fit [child]).
  const SkeletonCard({
    super.key,
    required this.child,
    this.height,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    this.radius = AppRadii.panel,
  });

  /// The skeleton, built from [ShimmerBox]es.
  final Widget child;

  /// Height, or null to fit [child].
  final double? height;

  /// Space between the card edge and [child].
  final EdgeInsetsGeometry padding;

  /// Corner radius.
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      decoration: AppDecorations.card(radius: radius),
      child: AppShimmer(child: child),
    );
  }
}
