import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/assets.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../orders/presentation/widgets/order_status_style.dart';
import '../../domain/status_summary.dart';
import '../cubit/status_stats_cubit.dart';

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
                  StatusStatsInitial() || StatusStatsLoading() => const _List(
                    children: [_RowsSkeleton()],
                  ),
                  StatusStatsLoaded() => _List(children: [_Rows(state: state)]),
                  StatusStatsEmpty() => _Fill(
                    child: EmptyView(
                      message: 'No status data yet.',
                      actionLabel: 'Refresh',
                      onAction: cubit.load,
                    ),
                  ),
                  StatusStatsFailure(:final failure) => _Fill(
                    child: AppErrorView(
                      message: failure.message,
                      icon: failure is NoConnectionFailure
                          ? Icons.wifi_off
                          : Icons.error_outline,
                      onRetry: cubit.load,
                    ),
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

class _List extends StatelessWidget {
  const _List({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSizes.statusListPadding,
          children: [...children, const PoweredByFooter()],
        ),
      ),
    );
  }
}

class _Fill extends StatelessWidget {
  const _Fill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            children: [
              Expanded(child: Center(child: child)),
              const PoweredByFooter(),
            ],
          ),
        ),
      ],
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
          _StatusRow(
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

/// One status: circle, name and chevron; open, it adds the two tiles and
/// the ratio.
class _StatusRow extends StatelessWidget {
  const _StatusRow({
    super.key,
    required this.row,
    required this.expanded,
    required this.onTap,
  });

  final StatusSummary row;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.panel);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Semantics(
            button: true,
            expanded: expanded,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: AppSizes.statusRowHeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.statusRowInset,
                      ),
                      child: Row(
                        children: [
                          StatusCircle(
                            status: row.status,
                            size: AppSizes.statusCircle,
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Text(
                              row.status.label,
                              style: AppTextStyles.row,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!expanded)
                            const Icon(
                              Icons.keyboard_arrow_down,
                              color: AppColors.textPrimary,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (expanded) _Details(row: row),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.row});

  final StatusSummary row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.statusTileInset,
        0,
        AppSizes.statusTileInset,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Tile(
                  color: AppColors.tileOrders,
                  label: 'No of Orders',
                  image: AppAssets.statusOrders,
                  value: Formatters.count(row.count),
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: _Tile(
                  color: AppColors.tileCharge,
                  label: 'Delivery Charge',
                  image: AppAssets.statusCharge,
                  value: Formatters.amount(row.deliveryChargeCents),
                  semanticValue: Formatters.lkr(row.deliveryChargeCents),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const SizedBox(width: AppSizes.tileIcon),
              Expanded(
                child: Text(
                  'Ratio   :   ${Formatters.percent(row.ratio)}',
                  style: AppTextStyles.row,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(
                width: AppSizes.tileIcon,
                child: Icon(
                  Icons.keyboard_arrow_up,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "No of Orders" or "Delivery Charge": a tinted tile with an icon and value.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.color,
    required this.label,
    required this.image,
    required this.value,
    this.semanticValue,
  });

  final Color color;
  final String label;
  final String image;
  final String value;
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: ${semanticValue ?? value}',
      excludeSemantics: true,
      child: Container(
        height: AppSizes.statusTileHeight,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: AppTextStyles.row, maxLines: 1),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  image,
                  width: AppSizes.tileIcon,
                  height: AppSizes.tileIcon,
                  fit: BoxFit.cover,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(value, style: AppTextStyles.row, maxLines: 1),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer in the shape of six collapsed rows.
class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Column(
        children: [
          for (var i = 0; i < StatusStatsCubit.collapsedCount; i++) ...[
            Container(
              height: AppSizes.statusRowHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.statusRowInset,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.panel),
                boxShadow: AppShadows.card,
              ),
              child: const AppShimmer(
                child: Row(
                  children: [
                    ShimmerBox(height: AppSizes.statusCircle, circle: true),
                    SizedBox(width: AppSpacing.lg),
                    ShimmerBox(width: 140, height: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.statusRowGap),
          ],
        ],
      ),
    );
  }
}
