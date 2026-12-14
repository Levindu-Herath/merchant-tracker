import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../bloc/order_list_bloc.dart';
import 'order_row.dart';

/// Rows plus the paging footer. Asks for the next page near the end.
class OrderListView extends StatelessWidget {
  /// Creates the list for [state]. Expects an [OrderListBloc] above it.
  const OrderListView({super.key, required this.state});

  /// How close to the end, in pixels, the next page is requested.
  static const _loadAhead = 300.0;

  /// The loaded rows, query and paging status.
  final OrderListLoaded state;

  bool _onScroll(BuildContext context, ScrollNotification n) {
    if (n.metrics.extentAfter < _loadAhead &&
        state.hasMore &&
        !state.loadingMore &&
        state.loadMoreFailure == null) {
      context.read<OrderListBloc>().add(const OrderListNextPageRequested());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final rows = state.visibleItems;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) => _onScroll(context, n),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSizes.orderListInset,
          0,
          AppSizes.orderListInset,
          AppSpacing.xl,
        ),
        itemCount: rows.length + 1,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSizes.orderRowGap),
        itemBuilder: (context, index) {
          if (index == rows.length) {
            return _Footer(state: state, noMatches: rows.isEmpty);
          }
          final order = rows[index];
          return OrderRow(
            key: ValueKey(order.id),
            order: order,
            onAction: (action) => context.push(switch (action) {
              OrderRowAction.viewDetails => AppRoutes.order(order.id),
              OrderRowAction.activity => AppRoutes.orderActivity(order.id),
              OrderRowAction.track => AppRoutes.orderTrack(order.id),
            }),
          );
        },
      ),
    );
  }
}

/// Under the rows: a spinner, a retry, "Load more", or no-match text.
class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.noMatches});

  final OrderListLoaded state;
  final bool noMatches;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OrderListBloc>();
    final failure = state.loadMoreFailure;
    final children = <Widget>[
      if (noMatches)
        Text(
          'No loaded orders match "${state.query}".',
          style: AppTextStyles.caption,
          textAlign: TextAlign.center,
        ),
      if (state.loadingMore)
        const SizedBox.square(
          dimension: AppSizes.buttonSpinner,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      else if (failure != null) ...[
        Text(
          failure.message,
          style: AppTextStyles.caption,
          textAlign: TextAlign.center,
        ),
        TextButton(
          onPressed: () => bloc.add(const OrderListNextPageRequested()),
          child: const Text('Retry'),
        ),
      ] else if (state.hasMore)
        // Also covers a search that leaves too few rows to scroll.
        TextButton(
          onPressed: () => bloc.add(const OrderListNextPageRequested()),
          child: const Text('Load more'),
        ),
    ];
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(children: children),
    );
  }
}

/// Shimmering rows in the shape of the order list.
class OrderListSkeleton extends StatelessWidget {
  /// Creates the skeleton.
  const OrderListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.orderListInset,
        ),
        itemCount: 8,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSizes.orderRowGap),
        itemBuilder: (_, _) => const SkeletonCard(
          height: AppSizes.orderRowHeight,
          child: Row(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 96, height: 14),
                  SizedBox(height: AppSpacing.xs),
                  ShimmerBox(width: 128, height: 12),
                ],
              ),
              Spacer(),
              ShimmerBox(width: 80, height: 22),
            ],
          ),
        ),
      ),
    );
  }
}
