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
import '../../domain/order_counts.dart';
import '../../domain/order_status.dart';
import '../cubit/order_summary_cubit.dart';
import '../widgets/order_count_tile.dart';
import '../widgets/order_status_style.dart';

/// One tile of the grid: which status it counts (null for All Orders) and
/// its icon from the Figma frame.
typedef _TileSpec = ({String label, OrderStatus? status, String? image});

/// Merchant Orders 8: eight live count tiles; each opens its order list.
class MyOrdersPage extends StatelessWidget {
  /// Creates the page. Expects an [OrderSummaryCubit] above it.
  const MyOrdersPage({super.key});

  /// Key of the tile for a status code, or `all`, for tests.
  static Key tileKey(String code) => Key('orders_tile_$code');

  /// The eight tiles in Figma order. Failed To Deliver and Rescheduled get
  /// their own status icons: the frame reused a check mark and Delivered's
  /// coins for them.
  static const List<_TileSpec> _tiles = [
    (label: 'All Orders', status: null, image: AppAssets.ordersCount),
    (
      label: 'Draft',
      status: OrderStatus.draft,
      image: AppAssets.deliveryCharge,
    ),
    (
      label: 'Confirmed',
      status: OrderStatus.confirmed,
      image: AppAssets.invoiceValue,
    ),
    (
      label: 'Cancelled',
      status: OrderStatus.cancelled,
      image: AppAssets.pendingInvoice,
    ),
    (
      label: 'Delivered',
      status: OrderStatus.delivered,
      image: AppAssets.paidInvoice,
    ),
    (
      label: 'Partially Delivered',
      status: OrderStatus.partiallyDelivered,
      image: AppAssets.approvedInvoice,
    ),
    (label: 'Rescheduled', status: OrderStatus.rescheduled, image: null),
    (
      label: 'Failed To Deliver',
      status: OrderStatus.failedToDeliver,
      image: null,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderSummaryCubit>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const MainAppBar(
        title: 'My Orders',
        titleStyle: AppTextStyles.pageTitleMedium,
      ),
      drawer: const AppDrawer(),
      body: BlocBuilder<OrderSummaryCubit, OrderSummaryState>(
        builder: (context, state) => switch (state) {
          OrderSummaryInitial() || OrderSummaryLoading() => const _Grid(),
          OrderSummaryLoaded(:final counts) => _Grid(counts: counts),
          OrderSummaryEmpty() => const EmptyView(
            message: 'No orders yet. New orders will show here.',
          ),
          OrderSummaryFailure(:final failure) => AppErrorView(
            message: failure.message,
            icon: failure is NoConnectionFailure
                ? Icons.wifi_off
                : Icons.error_outline,
            onRetry: cubit.retry,
          ),
        },
      ),
    );
  }
}

/// The 2 x 4 grid. Without [counts] it is the loading skeleton.
class _Grid extends StatelessWidget {
  const _Grid({this.counts});

  final OrderCounts? counts;

  @override
  Widget build(BuildContext context) {
    final counts = this.counts;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: Semantics(
          label: counts == null ? 'Loading' : null,
          child: GridView.count(
            crossAxisCount: 2,
            padding: AppSizes.orderGridPadding,
            crossAxisSpacing: AppSizes.orderGridColumnGap,
            mainAxisSpacing: AppSizes.orderGridRowGap,
            children: [
              for (final (index, spec) in MyOrdersPage._tiles.indexed)
                counts == null
                    ? const _TileSkeleton()
                    : OrderCountTile(
                        key: MyOrdersPage.tileKey(spec.status?.code ?? 'all'),
                        label: spec.label,
                        count: Formatters.compact(
                          spec.status == null
                              ? counts.total
                              : counts.of(spec.status!),
                        ),
                        hero: index < 2,
                        icon: _icon(spec, hero: index < 2),
                        onTap: () => context.push(
                          AppRoutes.ordersByStatus(spec.status?.code ?? 'all'),
                        ),
                      ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _icon(_TileSpec spec, {required bool hero}) {
    final size = hero ? AppSizes.orderTileHeroIcon : AppSizes.orderTileIcon;
    final image = spec.image;
    if (image != null) {
      return Image.asset(
        image,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
    }
    return StatusCircle(status: spec.status!, size: size);
  }
}

class _TileSkeleton extends StatelessWidget {
  const _TileSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: const AppShimmer(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShimmerBox(
              width: AppSizes.orderTileIcon,
              height: AppSizes.orderTileIcon,
            ),
            SizedBox(height: AppSpacing.sm),
            ShimmerBox(width: 64, height: 18),
            SizedBox(height: AppSpacing.sm),
            ShimmerBox(width: 88, height: 14),
          ],
        ),
      ),
    );
  }
}
