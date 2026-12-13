import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../remarks/presentation/cubit/remarks_cubit.dart';
import '../../../remarks/presentation/widgets/remarks_tab.dart';
import '../cubit/invoice_history_cubit.dart';
import '../cubit/order_history_cubit.dart';
import '../widgets/invoice_history_tab.dart';
import '../widgets/order_history_tab.dart';
import '../widgets/order_sheet.dart';

/// The tabs of `/orders/:id/activity`, in order, with their `tab` query
/// values.
enum ActivityTab {
  /// View Order Details 5.
  history('history', 'Order History'),

  /// View Order Details 6.
  invoices('invoices', 'Invoice History'),

  /// View Order Details 7.
  remarks('remarks', 'General Remark');

  const ActivityTab(this.query, this.label);

  /// Value of the `tab` query parameter.
  final String query;

  /// Tab text.
  final String label;

  /// The tab for a `tab` query value; Order History when missing or
  /// unknown.
  static ActivityTab fromQuery(String? value) {
    for (final tab in values) {
      if (tab.query == value) return tab;
    }
    return history;
  }
}

/// Order, invoice and remark activity of one order, as a sheet over the
/// order details. Expects an [OrderHistoryCubit], an [InvoiceHistoryCubit]
/// and a [RemarksCubit] above it.
class OrderActivityPage extends StatelessWidget {
  /// Creates the page, opening on [initialTab].
  const OrderActivityPage({
    super.key,
    required this.orderId,
    this.initialTab = ActivityTab.history,
  });

  /// The order shown.
  final String orderId;

  /// The tab shown first.
  final ActivityTab initialTab;

  /// Key of the close button, for tests.
  static const closeKey = Key('order_activity_close');

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: ActivityTab.values.length,
      initialIndex: initialTab.index,
      // A see-through scaffold over the dimmed screen, so snackbars from
      // the tabs show on top instead of behind the scrim.
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: OrderSheet(
          closeKey: closeKey,
          child: Column(
            children: [
              TabBar(
                labelStyle: AppTextStyles.tabLabel,
                unselectedLabelStyle: AppTextStyles.tabLabel,
                labelColor: AppColors.ink,
                unselectedLabelColor: AppColors.ink,
                labelPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                ),
                indicatorSize: TabBarIndicatorSize.label,
                indicator: UnderlineTabIndicator(
                  borderRadius: BorderRadius.circular(AppSizes.tabIndicator),
                  borderSide: const BorderSide(
                    width: AppSizes.tabIndicator,
                    color: AppColors.timeline,
                  ),
                ),
                dividerColor: Colors.transparent,
                tabs: [
                  for (final tab in ActivityTab.values) Tab(text: tab.label),
                ],
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    OrderHistoryTab(),
                    InvoiceHistoryTab(),
                    RemarksTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
