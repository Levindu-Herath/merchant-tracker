import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/timeline_skeleton.dart';
import '../../../../core/widgets/timeline_tile.dart';
import '../../domain/order_event.dart';
import '../cubit/order_history_cubit.dart';
import 'actor_line.dart';

/// View Order Details 5: status changes as a timeline, newest first, with
/// new ones appearing at the top live.
class OrderHistoryTab extends StatelessWidget {
  /// Creates the tab. Expects an [OrderHistoryCubit] above it.
  const OrderHistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderHistoryCubit>();
    return BlocBuilder<OrderHistoryCubit, OrderHistoryState>(
      builder: (context, state) => switch (state) {
        OrderHistoryInitial() ||
        OrderHistoryLoading() => const TimelineSkeleton(steps: 4),
        OrderHistoryLoaded(:final events) => ListView(
          padding: AppSizes.activityListPadding,
          children: [
            for (final (i, event) in events.indexed)
              TimelineTile(
                // Keyed by time and status so a new event slides in at
                // the top without rebuilding the others.
                key: ValueKey((event.status, event.createdAt)),
                isLast: i == events.length - 1,
                child: _EventStep(event),
              ),
          ],
        ),
        OrderHistoryEmpty() => const EmptyView(
          message: 'No status changes yet.',
          icon: Icons.history,
        ),
        OrderHistoryFailure(:final failure) => AppErrorView(
          message: failure.message,
          icon: failure is NoConnectionFailure
              ? Icons.wifi_off
              : Icons.error_outline,
          onRetry: cubit.retry,
        ),
      },
    );
  }
}

class _EventStep extends StatelessWidget {
  const _EventStep(this.event);

  final OrderEvent event;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Upper case, as in the frame.
        Text(event.status.label.toUpperCase(), style: AppTextStyles.detailLine),
        if (event.note.isNotEmpty)
          Text(event.note, style: AppTextStyles.detailLine),
        Text(
          Formatters.colomboDateTime(event.createdAt),
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: AppSpacing.sm),
        ActorLine(name: event.actorName, role: event.actorRole),
      ],
    );
  }
}
