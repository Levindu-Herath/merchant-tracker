import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
import '../../domain/export_record.dart';
import '../cubit/exports_cubit.dart';

/// Past Excel exports, live from Firestore. Tapping one rebuilds the file
/// and opens it, on this phone or another.
class ExportsPage extends StatelessWidget {
  /// Creates the page. Expects an [ExportsCubit] above it, watching.
  const ExportsPage({super.key});

  /// Key of the row for export [id], for tests.
  static Key rowKey(String id) => Key('export_$id');

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExportsCubit>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const MainAppBar(
        title: 'Exports',
        titleStyle: AppTextStyles.pageTitleMedium,
      ),
      drawer: const AppDrawer(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: BlocBuilder<ExportsCubit, ExportsState>(
            builder: (context, state) => switch (state) {
              ExportsInitial() || ExportsLoading() => const _Skeleton(),
              ExportsLoaded(:final records, :final openingId) => _List(
                records: records,
                openingId: openingId,
              ),
              ExportsEmpty() => const EmptyView(
                message:
                    'No exports yet. Use the download button on an order '
                    'list to make one.',
                icon: Icons.table_view_outlined,
              ),
              ExportsFailure(:final failure) => AppErrorView(
                message: failure.message,
                icon: failure is NoConnectionFailure
                    ? Icons.wifi_off
                    : Icons.error_outline,
                onRetry: cubit.retry,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.records, required this.openingId});

  final List<ExportRecord> records;
  final String? openingId;

  Future<void> _open(BuildContext context, ExportRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    final failure = await context.read<ExportsCubit>().open(record);
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSizes.orderListInset),
      itemCount: records.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.orderRowGap),
      itemBuilder: (context, index) {
        final record = records[index];
        final createdAt = record.createdAt;
        final opening = record.id == openingId;
        final details = [
          record.filterLabel,
          record.orderCount == 1 ? '1 order' : '${record.orderCount} orders',
          if (createdAt == null)
            'Sending…'
          else
            Formatters.colomboDateTime(createdAt),
        ].join(' · ');
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.panel),
            boxShadow: AppShadows.card,
          ),
          child: ListTile(
            key: ExportsPage.rowKey(record.id),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.panel),
            ),
            leading: const Icon(Icons.table_view, color: AppColors.success),
            title: Text(
              record.fileName,
              style: AppTextStyles.row,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(details, style: AppTextStyles.caption),
            trailing: opening
                ? const SizedBox.square(
                    dimension: AppSizes.buttonSpinner,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.open_in_new, color: AppColors.textSecondary),
            // One file at a time.
            onTap: openingId == null ? () => _open(context, record) : null,
          ),
        );
      },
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
        padding: const EdgeInsets.all(AppSizes.orderListInset),
        itemCount: 5,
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
                ShimmerBox(width: 28, height: 28),
                SizedBox(width: AppSpacing.lg),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 190, height: 14),
                    SizedBox(height: AppSpacing.xs),
                    ShimmerBox(width: 140, height: 12),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
