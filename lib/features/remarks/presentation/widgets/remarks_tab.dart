import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/timeline_skeleton.dart';
import '../../../../core/widgets/timeline_tile.dart';
import '../cubit/remarks_cubit.dart';
import 'add_remark_sheet.dart';
import 'remark_card.dart';

/// View Order Details 7: the order's remarks, live and newest first, with
/// an Add remark button.
class RemarksTab extends StatelessWidget {
  /// Creates the tab. Expects a [RemarksCubit] above it.
  const RemarksTab({super.key});

  /// Key of the Add remark button, for tests.
  static const addKey = Key('remarks_add');

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RemarksCubit>();
    return Stack(
      children: [
        Positioned.fill(
          child: BlocBuilder<RemarksCubit, RemarksState>(
            // The sheet's progress does not change the list.
            buildWhen: (a, b) =>
                a.withSubmission(const RemarkIdle()) !=
                b.withSubmission(const RemarkIdle()),
            builder: (context, state) => switch (state) {
              RemarksInitial() || RemarksLoading() => const TimelineSkeleton(),
              RemarksLoaded(:final remarks) => ListView(
                padding: AppSizes.activityListPadding,
                children: [
                  for (final (i, remark) in remarks.indexed)
                    TimelineTile(
                      key: ValueKey(remark.id),
                      isLast: i == remarks.length - 1,
                      gap: AppSpacing.xl,
                      child: RemarkCard(remark: remark),
                    ),
                ],
              ),
              RemarksEmpty() => const EmptyView(
                message: 'No remarks yet. Add the first one.',
                icon: Icons.chat_bubble_outline,
              ),
              RemarksFailure(:final failure) => AppErrorView(
                message: failure.message,
                icon: failure is NoConnectionFailure
                    ? Icons.wifi_off
                    : Icons.error_outline,
                onRetry: cubit.retry,
              ),
            },
          ),
        ),
        Positioned(
          right: AppSpacing.lg,
          bottom: AppSpacing.lg,
          child: FloatingActionButton.extended(
            key: addKey,
            heroTag: null,
            onPressed: () => AddRemarkSheet.show(context),
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('Add remark'),
          ),
        ),
      ],
    );
  }
}
