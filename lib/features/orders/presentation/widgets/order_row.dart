import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/order_status.dart';
import '../../domain/order_summary.dart';
import '../../../../core/widgets/order_status_style.dart';

/// What the ⋮ menu of an order row can do.
enum OrderRowAction {
  /// Open the order details.
  viewDetails('View details'),

  /// Open the history, invoices and remarks tabs.
  activity('Activity'),

  /// Open the tracking map. Only once the order has left the merchant.
  track('Track order');

  const OrderRowAction(this.label);

  /// Menu text.
  final String label;

  /// The actions offered for an order in [status].
  static List<OrderRowAction> forStatus(OrderStatus status) => [
    viewDetails,
    activity,
    if (status.hasLeftMerchant) track,
  ];
}

/// One white row of Merchant Orders 3: order ID, customer name, an order
/// status chip and the ⋮ menu.
class OrderRow extends StatelessWidget {
  /// Creates a row.
  const OrderRow({super.key, required this.order, required this.onAction});

  /// The order shown.
  final OrderSummary order;

  /// Called with the chosen action; tapping the row is
  /// [OrderRowAction.viewDetails].
  final ValueChanged<OrderRowAction> onAction;

  /// Key of the ⋮ button for [id], for tests.
  static Key menuKey(String id) => Key('order_menu_$id');

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.panel);
    return Container(
      height: AppSizes.orderRowHeight,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: () => onAction(OrderRowAction.viewDetails),
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.id,
                        style: AppTextStyles.row,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSizes.lineGap),
                      Text(
                        order.customerName,
                        style: AppTextStyles.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                // Order statuses only: the Figma frame showed invoice
                // statuses (Paid, Pending) in some rows.
                StatusChip(label: order.status.label, tone: order.status.tone),
                PopupMenuButton<OrderRowAction>(
                  key: menuKey(order.id),
                  tooltip: 'More for ${order.id}',
                  icon: const Icon(
                    Icons.more_vert,
                    color: AppColors.textSecondary,
                  ),
                  onSelected: onAction,
                  itemBuilder: (_) => [
                    for (final action in OrderRowAction.forStatus(order.status))
                      PopupMenuItem(value: action, child: Text(action.label)),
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
