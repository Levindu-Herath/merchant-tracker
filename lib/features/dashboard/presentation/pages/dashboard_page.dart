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
import '../../../../core/widgets/stat_card.dart';
import '../../domain/dashboard_summary.dart';
import '../cubit/dashboard_cubit.dart';
import '../widgets/dashboard_card.dart';

/// Dashboard 4: Orders Statistics, Finance Statistics and the link to
/// Status Statistics. Pull down to refresh.
class DashboardPage extends StatelessWidget {
  /// Creates the page. Expects a [DashboardCubit] above it.
  const DashboardPage({super.key});

  /// The Status Statistics card, for tests.
  static const statusCardKey = Key('dashboard_status_card');

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const MainAppBar(title: 'Dashboard'),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: cubit.refresh,
        child: BlocBuilder<DashboardCubit, DashboardState>(
          builder: (context, state) => switch (state) {
            DashboardInitial() || DashboardLoading() => const _Scroll(
              children: [_DashboardSkeleton()],
            ),
            DashboardLoaded(:final summary) => _Scroll(
              children: [_Statistics(summary: summary)],
            ),
            DashboardEmpty() => _Scroll(
              fill: true,
              children: [
                EmptyView(
                  message: 'No orders yet. Your totals will show here.',
                  actionLabel: 'Refresh',
                  onAction: cubit.load,
                ),
              ],
            ),
            DashboardFailure(:final failure) => _Scroll(
              fill: true,
              children: [
                AppErrorView(
                  message: failure.message,
                  icon: failure is NoConnectionFailure
                      ? Icons.wifi_off
                      : Icons.error_outline,
                  onRetry: cubit.load,
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}

/// Always scrollable, so pull to refresh works in every state.
class _Scroll extends StatelessWidget {
  const _Scroll({required this.children, this.fill = false});

  final List<Widget> children;

  /// Centres a single error or empty view in the space.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    if (fill) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                Expanded(child: Center(child: children.single)),
                const PoweredByFooter(),
              ],
            ),
          ),
        ],
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSizes.dashboardPadding,
          children: [...children, const PoweredByFooter()],
        ),
      ),
    );
  }
}

class _Statistics extends StatelessWidget {
  const _Statistics({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardCard(
          title: 'Orders Statistics',
          child: StatPair(
            left: StatCard(
              image: AppAssets.ordersCount,
              value: Formatters.compact(summary.ordersCount),
              label: 'Orders Count',
              large: true,
            ),
            right: StatCard(
              image: AppAssets.deliveryCharge,
              value: Formatters.compactRupees(summary.totalDeliveryChargeCents),
              label: 'Total Delivery Charge',
              large: true,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        DashboardCard(
          title: 'Finance Statistics',
          child: Column(
            children: [
              StatPair(
                left: StatCard(
                  image: AppAssets.invoiceValue,
                  value: Formatters.compactRupees(summary.invoiceValueCents),
                  label: 'Invoice value',
                ),
                right: StatCard(
                  image: AppAssets.pendingInvoice,
                  value: Formatters.compactRupees(summary.pendingInvoiceCents),
                  label: 'Pending Invoice',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              StatPair(
                left: StatCard(
                  image: AppAssets.paidInvoice,
                  value: Formatters.compactRupees(summary.paidInvoiceCents),
                  label: 'Paid Invoice value',
                ),
                right: StatCard(
                  image: AppAssets.approvedInvoice,
                  value: Formatters.compactRupees(summary.approvedInvoiceCents),
                  label: 'Approved Invoice',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const _StatusStatisticsCard(),
      ],
    );
  }
}

/// "Status Statistics" with "show details", which opens Dashboard 6.
class _StatusStatisticsCard extends StatelessWidget {
  const _StatusStatisticsCard();

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        child: InkWell(
          key: DashboardPage.statusCardKey,
          borderRadius: radius,
          onTap: () => context.push(AppRoutes.dashboardStatus),
          child: Padding(
            padding: AppSizes.statusCardPadding,
            child: Row(
              children: [
                Image.asset(
                  AppAssets.statusStatistics,
                  width: AppSizes.tileIcon,
                  height: AppSizes.tileIcon,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: AppSpacing.xl),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status Statistics',
                        style: AppTextStyles.sectionTitle,
                      ),
                      SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'show details',
                          style: AppTextStyles.detailsLink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White cards with shimmering blocks where the figures will be.
class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget stat() => const Row(
      children: [
        ShimmerBox(width: AppSizes.statIcon, height: AppSizes.statIcon),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 64, height: 22),
              SizedBox(height: AppSpacing.sm),
              ShimmerBox(width: 80, height: 14),
            ],
          ),
        ),
      ],
    );
    Widget card(String title, int rows) => DashboardCard(
      title: title,
      child: AppShimmer(
        child: Column(
          children: [
            for (var i = 0; i < rows; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.xl),
              StatPair(left: stat(), right: stat()),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      label: 'Loading',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card('Orders Statistics', 1),
          const SizedBox(height: AppSpacing.xl),
          card('Finance Statistics', 2),
          const SizedBox(height: AppSpacing.xl),
          const _StatusStatisticsCard(),
        ],
      ),
    );
  }
}
