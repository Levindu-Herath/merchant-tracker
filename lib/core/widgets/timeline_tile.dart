import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';

/// One step of the light-blue timeline on the order sheets: a dot with the
/// line running down the left, and [child] on the right.
///
/// The line joins each dot to the next. On the [isLast] step it stops at
/// the dot, unless [endDot] carries it on to a closing dot, as on View
/// Order Details.
class TimelineTile extends StatelessWidget {
  /// Creates a step.
  const TimelineTile({
    super.key,
    required this.child,
    this.isLast = false,
    this.endDot = false,
    this.gap = AppSpacing.xxxl,
  });

  /// The step's content.
  final Widget child;

  /// Whether this is the final step.
  final bool isLast;

  /// On the final step, run the line on to a second dot.
  final bool endDot;

  /// Space below the content, before the next step.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final line = !isLast || endDot;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: AppSizes.timelineGutter,
            child: Column(
              children: [
                const _Dot(),
                if (line)
                  const Expanded(
                    child: VerticalDivider(
                      width: AppSizes.timelineLine,
                      thickness: AppSizes.timelineLine,
                      color: AppColors.timeline,
                    ),
                  ),
                if (isLast && endDot) const _Dot(),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : gap),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.timeline,
        shape: BoxShape.circle,
      ),
      child: SizedBox.square(dimension: AppSizes.timelineDot),
    );
  }
}
