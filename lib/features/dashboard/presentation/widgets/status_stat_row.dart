import 'package:flutter/material.dart';

import '../../../../app/assets.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/order_status_style.dart';
import '../../domain/status_summary.dart';

/// One status: circle, name and chevron; open, it adds the two tiles and
/// the ratio.
class StatusStatRow extends StatelessWidget {
  /// Creates the row for [row].
  const StatusStatRow({
    super.key,
    required this.row,
    required this.expanded,
    required this.onTap,
  });

  /// The status and its numbers.
  final StatusSummary row;

  /// Whether the tiles and ratio are shown.
  final bool expanded;

  /// Opens or closes the row.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.panel);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Semantics(
            button: true,
            expanded: expanded,
            child: AnimatedSize(
              duration: AppDurations.expand,
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: AppSizes.statusRowHeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.statusRowInset,
                      ),
                      child: Row(
                        children: [
                          StatusCircle(
                            status: row.status,
                            size: AppSizes.statusCircle,
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Text(
                              row.status.label,
                              style: AppTextStyles.row,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!expanded)
                            const Icon(
                              Icons.keyboard_arrow_down,
                              color: AppColors.textPrimary,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (expanded) _Details(row: row),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.row});

  final StatusSummary row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.statusTileInset,
        0,
        AppSizes.statusTileInset,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Tile(
                  color: AppColors.tileOrders,
                  label: 'No of Orders',
                  image: AppAssets.statusOrders,
                  value: Formatters.count(row.count),
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: _Tile(
                  color: AppColors.tileCharge,
                  label: 'Delivery Charge',
                  image: AppAssets.statusCharge,
                  value: Formatters.amount(row.deliveryChargeCents),
                  semanticValue: Formatters.lkr(row.deliveryChargeCents),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const SizedBox(width: AppSizes.tileIcon),
              Expanded(
                child: Text(
                  'Ratio   :   ${Formatters.percent(row.ratio)}',
                  style: AppTextStyles.row,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(
                width: AppSizes.tileIcon,
                child: Icon(
                  Icons.keyboard_arrow_up,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "No of Orders" or "Delivery Charge": a tinted tile with an icon and value.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.color,
    required this.label,
    required this.image,
    required this.value,
    this.semanticValue,
  });

  final Color color;
  final String label;
  final String image;
  final String value;
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: ${semanticValue ?? value}',
      excludeSemantics: true,
      child: Container(
        height: AppSizes.statusTileHeight,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: AppTextStyles.row, maxLines: 1),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  image,
                  width: AppSizes.tileIcon,
                  height: AppSizes.tileIcon,
                  fit: BoxFit.cover,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(value, style: AppTextStyles.row, maxLines: 1),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
