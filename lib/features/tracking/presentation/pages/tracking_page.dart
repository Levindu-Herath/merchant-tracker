import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../cubit/tracking_cubit.dart';
import '../widgets/tracking_map.dart';
import '../widgets/tracking_sheet.dart';

/// `/orders/:id/track`: the order on an OpenStreetMap map, with its
/// checkpoints in a draggable sheet.
class TrackingPage extends StatelessWidget {
  /// Creates the page. Expects a [TrackingCubit] above it, loading.
  const TrackingPage({
    super.key,
    required this.orderId,
    this.tileProvider,
    this.clock = DateTime.now,
  });

  /// The order tracked.
  final String orderId;

  /// Map tiles; null uses OpenStreetMap. Tests pass an offline provider.
  final TileProvider? tileProvider;

  /// The current time, for the ETA's "today".
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TrackingCubit>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Back',
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.order(orderId)),
        ),
        title: Text('Track $orderId', style: AppTextStyles.pageTitleMedium),
        centerTitle: true,
      ),
      body: BlocBuilder<TrackingCubit, TrackingState>(
        builder: (context, state) => switch (state) {
          TrackingInitial() || TrackingLoading() => const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading'),
          ),
          TrackingLoaded(:final tracking, :final status) => LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned.fill(
                  child: TrackingMap(
                    tracking: tracking,
                    status: status,
                    tileProvider: tileProvider,
                    bottomInset:
                        constraints.maxHeight * AppSizes.trackingSheetInitial,
                  ),
                ),
                TrackingSheet(tracking: tracking, status: status, now: clock()),
              ],
            ),
          ),
          TrackingNotStarted() => const EmptyView(
            message: TrackingNotStarted.message,
            icon: Icons.local_shipping_outlined,
          ),
          TrackingFailure(:final failure) => AppErrorView(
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
