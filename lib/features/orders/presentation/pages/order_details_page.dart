import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../cubit/order_details_cubit.dart';
import '../widgets/order_sheet.dart';
import '../widgets/order_timeline.dart';

/// View Order Details: a rounded sheet over the list (or over My Orders
/// when opened from a notification), with a timeline of the order, the
/// merchant and the customer.
class OrderDetailsPage extends StatelessWidget {
  /// Creates the sheet. Expects an [OrderDetailsCubit] above it.
  const OrderDetailsPage({super.key, required this.orderId});

  /// The order shown, also for the activity link before details load.
  final String orderId;

  /// Key of the close button, for tests.
  static const closeKey = Key('order_details_close');

  /// Key of the chevron that opens the activity tabs, for tests.
  static const activityKey = Key('order_details_activity');

  /// The route page: see-through, over the screen it was opened from.
  static Page<void> sheetPage({required LocalKey key, required Widget child}) =>
      OrderSheet.page(
        key: key,
        barrierLabel: 'Close order details',
        child: child,
      );

  /// Pops back to the list; opened directly, goes to My Orders.
  static void close(BuildContext context) => OrderSheet.close(context);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderDetailsCubit>();
    return OrderSheet(
      closeKey: closeKey,
      child: Column(
        children: [
          Text(
            'View Order Details',
            style: AppTextStyles.sheetTitle,
            semanticsLabel: 'View order details',
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: BlocBuilder<OrderDetailsCubit, OrderDetailsState>(
              builder: (context, state) => switch (state) {
                OrderDetailsInitial() ||
                OrderDetailsLoading() => const _Skeleton(),
                OrderDetailsLoaded(:final order) => OrderTimeline(order: order),
                OrderDetailsNotFound(:final message) => AppErrorView(
                  message: message,
                  icon: Icons.search_off,
                  actionLabel: 'Back',
                  onRetry: () => close(context),
                ),
                OrderDetailsFailure(:final failure) => AppErrorView.failure(
                  failure,
                  onRetry: cubit.retry,
                ),
              },
            ),
          ),
          IconButton(
            key: activityKey,
            tooltip: 'Order activity',
            icon: const Icon(
              Icons.keyboard_double_arrow_down,
              color: AppColors.textPrimary,
            ),
            onPressed: () => context.push(AppRoutes.orderActivity(orderId)),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: const Padding(
        padding: EdgeInsets.fromLTRB(
          AppSizes.timelineGutter,
          0,
          AppSpacing.lg,
          0,
        ),
        child: AppShimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ShimmerBox(
                    width: AppSizes.orderIllustration,
                    height: AppSizes.orderIllustration,
                  ),
                  SizedBox(width: AppSpacing.md),
                  ShimmerBox(width: 110, height: 30),
                ],
              ),
              SizedBox(height: AppSpacing.xl),
              ShimmerBox(width: 140, height: 18),
              SizedBox(height: AppSpacing.md),
              ShimmerBox(width: 220, height: 14),
              SizedBox(height: AppSpacing.sm),
              ShimmerBox(width: 180, height: 14),
              SizedBox(height: AppSpacing.xl),
              ShimmerBox(width: 140, height: 18),
              SizedBox(height: AppSpacing.md),
              ShimmerBox(width: 200, height: 14),
              SizedBox(height: AppSpacing.sm),
              ShimmerBox(width: 160, height: 14),
            ],
          ),
        ),
      ),
    );
  }
}
