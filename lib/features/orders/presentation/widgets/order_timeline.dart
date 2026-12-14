import 'package:flutter/material.dart';

import '../../../../app/assets.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/order_status_style.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/widgets/timeline_tile.dart';
import '../../domain/order.dart';

/// The three timeline steps: order, merchant, customer.
class OrderTimeline extends StatelessWidget {
  /// Creates the timeline for [order].
  const OrderTimeline({super.key, required this.order});

  /// The order shown.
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

/// A timeline step with an optional heading above its lines.
class _Step extends StatelessWidget {
  const _Step({required this.child, this.heading, this.last = false});

  final String? heading;
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final heading = this.heading;
    return TimelineTile(
      isLast: last,
      endDot: true,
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
