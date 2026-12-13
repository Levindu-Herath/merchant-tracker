import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/export_record.dart';
import '../../domain/order_status.dart';
import '../bloc/order_list_bloc.dart';
import '../cubit/export_cubit.dart';
import 'export_ready_sheet.dart';

/// The download icon on the order list: exports the current filter to
/// Excel, shows progress, then offers Open and Share.
class ExportButton extends StatelessWidget {
  /// Creates the button. Expects an [ExportCubit] and an [OrderListBloc]
  /// above it.
  const ExportButton({super.key});

  /// Key of the download icon, for tests.
  static const downloadKey = Key('order_list_download');

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExportCubit>();
    final canExport = context.select(
      (OrderListBloc b) => b.state is OrderListLoaded,
    );
    final filter = context.select((OrderListBloc b) => b.state.filter);
    return BlocConsumer<ExportCubit, ExportState>(
      listenWhen: (_, state) =>
          state is ExportReady || state is ExportEmpty || state is ExportFailed,
      listener: (context, state) => _onResult(context, state, filter),
      builder: (context, state) => switch (state) {
        ExportInProgress(:final done, :final total, :final progress) =>
          Semantics(
            label: total == null
                ? 'Preparing the Excel file'
                : 'Exporting $done of $total orders',
            child: SizedBox.square(
              dimension: kMinInteractiveDimension,
              child: Center(
                child: SizedBox.square(
                  dimension: AppSizes.buttonSpinner,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 2,
                  ),
                ),
              ),
            ),
          ),
        ExportIdle() ||
        ExportReady() ||
        ExportEmpty() ||
        ExportFailed() => IconButton(
          key: downloadKey,
          tooltip: 'Download as Excel',
          icon: const Icon(Icons.file_download_outlined),
          onPressed: canExport
              ? () => cubit.exportOrders(status: filter)
              : null,
        ),
      },
    );
  }

  static Future<void> _onResult(
    BuildContext context,
    ExportState state,
    OrderStatus? filter,
  ) async {
    final cubit = context.read<ExportCubit>();
    final messenger = ScaffoldMessenger.of(context);
    switch (state) {
      case ExportReady(:final backup):
        if (backup == BackupOutcome.failed) {
          // The file is fine; only the copy in the account is missing.
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                "Saved on this phone, but the backup to your account "
                "didn't go through.",
              ),
            ),
          );
        }
        await ExportReadySheet.show(context);
        cubit.dismiss();
      case ExportEmpty():
        messenger.showSnackBar(
          const SnackBar(content: Text('No orders to export.')),
        );
        cubit.dismiss();
      case ExportFailed(:final failure):
        messenger.showSnackBar(
          SnackBar(
            content: Text(failure.message),
            action: failure.canRetry
                ? SnackBarAction(
                    label: 'Retry',
                    onPressed: () => cubit.exportOrders(status: filter),
                  )
                : null,
          ),
        );
        cubit.dismiss();
      case ExportIdle() || ExportInProgress():
        break;
    }
  }
}
