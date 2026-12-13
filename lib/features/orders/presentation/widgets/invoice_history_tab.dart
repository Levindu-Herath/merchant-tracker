import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/timeline_skeleton.dart';
import '../../../../core/widgets/timeline_tile.dart';
import '../../domain/invoice.dart';
import '../cubit/invoice_history_cubit.dart';
import 'actor_line.dart';

/// View Order Details 6: the invoice steps (pending, approved, deposited,
/// paid) as a timeline, newest first, with LKR amounts.
class InvoiceHistoryTab extends StatelessWidget {
  /// Creates the tab. Expects an [InvoiceHistoryCubit] above it.
  const InvoiceHistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InvoiceHistoryCubit>();
    return BlocBuilder<InvoiceHistoryCubit, InvoiceHistoryState>(
      builder: (context, state) => switch (state) {
        InvoiceHistoryInitial() ||
        InvoiceHistoryLoading() => const TimelineSkeleton(),
        InvoiceHistoryLoaded(:final invoices) => ListView(
          padding: AppSizes.activityListPadding,
          children: [
            for (final (i, invoice) in invoices.indexed)
              TimelineTile(
                isLast: i == invoices.length - 1,
                child: _InvoiceStep(invoice),
              ),
          ],
        ),
        InvoiceHistoryEmpty() => const EmptyView(
          message: 'No invoice for this order yet.',
          icon: Icons.receipt_long_outlined,
        ),
        InvoiceHistoryFailure(:final failure) => AppErrorView(
          message: failure.message,
          icon: failure is NoConnectionFailure
              ? Icons.wifi_off
              : Icons.error_outline,
          onRetry: cubit.retry,
        ),
      },
    );
  }
}

class _InvoiceStep extends StatelessWidget {
  const _InvoiceStep(this.invoice);

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(invoice.status.label, style: AppTextStyles.detailLine),
        Text(
          Formatters.lkr(invoice.amountCents),
          style: AppTextStyles.detailLine,
        ),
        Text(
          Formatters.colomboDateTime(invoice.createdAt),
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: AppSpacing.sm),
        ActorLine(name: invoice.actorName, role: invoice.actorRole),
      ],
    );
  }
}
