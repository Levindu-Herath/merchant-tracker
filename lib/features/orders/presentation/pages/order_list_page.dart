import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../bloc/order_list_bloc.dart';
import '../widgets/order_row.dart';

/// Merchant Orders 3: the orders for one status (or all), with search,
/// pull to refresh and infinite scroll.
class OrderListPage extends StatelessWidget {
  /// Creates the page. Expects an [OrderListBloc] above it, already
  /// started.
  const OrderListPage({super.key});

  /// Key of the disabled Excel download button, for tests.
  static const downloadKey = Key('order_list_download');

  /// Key of the search box, for tests.
  static const searchKey = Key('order_list_search');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const MainAppBar(
        title: 'My Orders',
        titleStyle: AppTextStyles.pageTitleMedium,
      ),
      drawer: const AppDrawer(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: const Column(
            children: [
              _Header(),
              _SearchField(),
              Expanded(child: _Body()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back chevron, "All Orders" or the status, and the download icon.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final title = context.select((OrderListBloc b) => b.state.title);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.chevron_left, color: AppColors.ink),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(AppRoutes.orders),
          ),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.sectionTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Wired up in the export branch.
          const IconButton(
            key: OrderListPage.downloadKey,
            tooltip: 'Download as Excel',
            icon: Icon(Icons.file_download_outlined),
            onPressed: null,
          ),
        ],
      ),
    );
  }
}

/// Searches the loaded rows by order ID or customer name.
class _SearchField extends StatefulWidget {
  const _SearchField();

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) {
    context.read<OrderListBloc>().add(OrderSearchChanged(text));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.orderListInset,
        AppSpacing.xs,
        AppSizes.orderListInset,
        AppSpacing.md,
      ),
      child: TextField(
        key: OrderListPage.searchKey,
        controller: _controller,
        onChanged: _changed,
        textInputAction: TextInputAction.search,
        style: AppTextStyles.body,
        decoration: AppInputs.search(
          hint: 'Search order ID or customer',
          suffix: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _controller.clear();
                    _changed('');
                  },
                ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OrderListBloc>();
    return BlocBuilder<OrderListBloc, OrderListState>(
      builder: (context, state) => switch (state) {
        OrderListInitial() || OrderListLoading() => const _Skeleton(),
        OrderListLoaded() => _Refreshable(child: _List(state: state)),
        OrderListEmpty() => const _Refreshable(
          child: _Scrollable(child: EmptyView(message: 'No orders here yet.')),
        ),
        OrderListFailure(:final failure) => AppErrorView(
          message: failure.message,
          icon: failure is NoConnectionFailure
              ? Icons.wifi_off
              : Icons.error_outline,
          onRetry: () => bloc.add(const OrderListRefreshed()),
        ),
      },
    );
  }
}

/// Pull to refresh; the spinner stops when the reload finishes.
class _Refreshable extends StatelessWidget {
  const _Refreshable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () {
        final done = Completer<void>();
        context.read<OrderListBloc>().add(OrderListRefreshed(done: done));
        return done.future;
      },
      child: child,
    );
  }
}

/// Makes a short view scrollable so it can be pulled to refresh.
class _Scrollable extends StatelessWidget {
  const _Scrollable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}

/// Rows plus the paging footer. Asks for the next page near the end.
class _List extends StatelessWidget {
  const _List({required this.state});

  /// How close to the end, in pixels, the next page is requested.
  static const _loadAhead = 300.0;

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

class _Skeleton extends StatelessWidget {
  const _Skeleton();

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
        itemBuilder: (_, _) => Container(
          height: AppSizes.orderRowHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.panel),
            boxShadow: AppShadows.card,
          ),
          child: const AppShimmer(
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
      ),
    );
  }
}
