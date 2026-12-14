import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/footer_scroll.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../cubit/status_stats_cubit.dart';
import '../widgets/status_rows_skeleton.dart';
import '../widgets/status_stat_row.dart';

/// Dashboard 6: one expandable row per order status, the first six shown
/// until "see more" is tapped.
class StatusStatsPage extends StatelessWidget {
  /// Creates the page. Expects a [StatusStatsCubit] above it.
  const StatusStatsPage({super.key});

  /// The "see more" / "see less" button, for tests.
  static const seeMoreKey = Key('status_see_more');

  /// Key of the row for a status code, for tests.
  static Key rowKey(String code) => Key('status_row_$code');

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StatusStatsCubit>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const MainAppBar(),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          const _BackHeader(),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: cubit.refresh,
              child: BlocBuilder<StatusStatsCubit, StatusStatsState>(
                builder: (context, state) => switch (state) {
                  StatusStatsInitial() ||
                  StatusStatsLoading() => const FooterListView(
                    padding: AppSizes.statusListPadding,
                    children: [StatusRowsSkeleton()],
                  ),
                  StatusStatsLoaded() => FooterListView(
                    padding: AppSizes.statusListPadding,
                    children: [_Rows(state: state)],
                  ),
                  StatusStatsEmpty() => FooterFill(
                    child: EmptyView(
                      message: 'No status data yet.',
                      actionLabel: 'Refresh',
                      onAction: cubit.load,
                    ),
                  ),
                  StatusStatsFailure(:final failure) => FooterFill(
                    child: AppErrorView.failure(failure, onRetry: cubit.load),
                  ),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Back arrow and "Status Statistics" under the app bar.
class _BackHeader extends StatelessWidget {
  const _BackHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        top: AppSpacing.sm,
        bottom: AppSpacing.xs,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Back',
            color: AppColors.textPrimary,
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.dashboard),
          ),
          Semantics(
            header: true,
            child: const Text(
              'Status Statistics',
              style: AppTextStyles.sectionTitle,
            ),
          ),
        ],
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.state});

  final StatusStatsLoaded state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StatusStatsCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in state.visibleRows) ...[
          StatusStatRow(
            key: StatusStatsPage.rowKey(row.status.code),
            row: row,
            expanded: state.expanded.contains(row.status),
            onTap: () => cubit.toggle(row.status),
          ),
          const SizedBox(height: AppSizes.statusRowGap),
        ],
        if (state.hasMore)
          Center(
            child: TextButton(
              key: StatusStatsPage.seeMoreKey,
              onPressed: cubit.toggleShowAll,
              child: Column(
                children: [
                  Text(
                    state.showAll ? 'see less' : 'see more',
                    style: AppTextStyles.seeMore,
                  ),
                  Icon(
                    state.showAll
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.seeMore,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
