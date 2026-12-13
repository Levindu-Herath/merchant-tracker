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
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/order.dart';
import '../cubit/order_details_cubit.dart';
import '../widgets/order_status_style.dart';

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

  /// The route page: see-through, so the screen it was opened from stays
  /// visible, dimmed, behind the sheet.
  static Page<void> sheetPage({required LocalKey key, required Widget child}) =>
      CustomTransitionPage<void>(
        key: key,
        opaque: false,
        barrierDismissible: true,
        barrierColor: AppColors.scrim,
        barrierLabel: 'Close order details',
        child: child,
        transitionsBuilder: (context, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
              .animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
          child: FadeTransition(opacity: animation, child: child),
        ),
      );

  /// Pops back to the list; opened directly, goes to My Orders.
  static void close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppRoutes.orders);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderDetailsCubit>();
    return SafeArea(
      child: Padding(
        // Below the app bar of the screen underneath, as in the frame.
        padding: AppSizes.detailsSheetMargin.add(
          const EdgeInsets.only(top: MainAppBar.height),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.card),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      key: closeKey,
                      tooltip: 'Close',
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () => close(context),
                    ),
                  ),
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
                        OrderDetailsLoaded(:final order) => _Timeline(
                          order: order,
                        ),
                        OrderDetailsNotFound(:final message) => AppErrorView(
                          message: message,
                          icon: Icons.search_off,
                          actionLabel: 'Back',
                          onRetry: () => close(context),
                        ),
                        OrderDetailsFailure(:final failure) => AppErrorView(
                          message: failure.message,
                          icon: failure is NoConnectionFailure
                              ? Icons.wifi_off
                              : Icons.error_outline,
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
                    onPressed: () =>
                        context.push(AppRoutes.orderActivity(orderId)),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The three timeline steps: order, merchant, customer.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final merchant = order.merchant;
    final customer = order.customer;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      child: Column(
        children: [
          _Step(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  AppAssets.orderReceipt,
                  width: AppSizes.orderIllustration,
                  height: AppSizes.orderIllustration,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _IdChip(order.id),
                          StatusChip(
                            label: order.status.label,
                            tone: order.status.tone,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _Lines([
                        'COD: ${Formatters.lkr(order.codCents)}',
                        'Weight: ${Formatters.weight(order.weightKg)}',
                        'Created on: '
                            '${Formatters.colomboDateTime(order.createdAt)}',
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _Step(
            heading: 'Merchant Details',
            child: _Lines([
              merchant.name,
              merchant.code,
              'Pickup Address: ${merchant.pickupAddress}',
              'Origin City: ${merchant.originCity}',
              'Origin Warehouse: ${merchant.originWarehouse}',
            ]),
          ),
          _Step(
            heading: 'Customer Details',
            last: true,
            child: _Lines([
              customer.name,
              customer.city,
              ?customer.email,
              customer.phone,
              'Destination City: ${customer.destinationCity}',
              'Destination Warehouse: ${customer.destinationWarehouse}',
            ]),
          ),
        ],
      ),
    );
  }
}

/// One timeline step: a dot and the line down the left, content on the
/// right. The [last] step ends the line with a second dot.
class _Step extends StatelessWidget {
  const _Step({required this.child, this.heading, this.last = false});

  final String? heading;
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final heading = this.heading;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: AppSizes.timelineGutter,
            child: Column(
              children: [
                const _Dot(),
                const Expanded(
                  child: VerticalDivider(
                    width: AppSizes.timelineLine,
                    thickness: AppSizes.timelineLine,
                    color: AppColors.timeline,
                  ),
                ),
                if (last) const _Dot(),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.xxxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (heading != null) ...[
                    Text(heading, style: AppTextStyles.detailHeading),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  child,
                ],
              ),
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

class _IdChip extends StatelessWidget {
  const _IdChip(this.id);

  final String id;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.idChip,
        borderRadius: BorderRadius.circular(AppRadii.panel),
      ),
      child: Text(id, style: AppTextStyles.idChip),
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines(this.lines);

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines) Text(line, style: AppTextStyles.detailLine),
      ],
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
