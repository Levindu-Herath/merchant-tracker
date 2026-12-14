import 'package:flutter/material.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/status_colors.dart';
import '../../features/orders/domain/order_status.dart';

/// Icon, circle colour and chip tone for each [OrderStatus].
///
/// Kept out of the domain so it stays pure Dart. The Figma frame repeats
/// icons across statuses (a check for Confirmed, Picked Up and Partially
/// Delivered, a plus for Delivered); here every status gets its own.
extension OrderStatusStyle on OrderStatus {
  /// Glyph shown inside the status circle.
  IconData get icon => switch (this) {
    OrderStatus.draft => Icons.edit_outlined,
    OrderStatus.confirmed => Icons.check,
    OrderStatus.pickupRiderAssigned => Icons.add,
    OrderStatus.pickedUp => Icons.inventory_2_outlined,
    OrderStatus.receivedOriginWarehouse => Icons.warehouse_outlined,
    OrderStatus.inTransit => Icons.local_shipping_outlined,
    OrderStatus.receivedDestinationWarehouse =>
      Icons.store_mall_directory_outlined,
    OrderStatus.outForDelivery => Icons.delivery_dining_outlined,
    OrderStatus.delivered => Icons.done_all,
    OrderStatus.partiallyDelivered => Icons.rule,
    OrderStatus.failedToDeliver => Icons.close,
    OrderStatus.rescheduled => Icons.event_repeat,
    OrderStatus.cancelled => Icons.block,
    OrderStatus.unknown => Icons.help_outline,
  };

  /// Fill of the circle behind [icon].
  Color get circleColor => switch (this) {
    OrderStatus.draft || OrderStatus.unknown => StatusCircleColors.grey,
    OrderStatus.confirmed => StatusCircleColors.green,
    OrderStatus.pickupRiderAssigned => StatusCircleColors.purple,
    OrderStatus.pickedUp => StatusCircleColors.orange,
    OrderStatus.receivedOriginWarehouse ||
    OrderStatus.receivedDestinationWarehouse => StatusCircleColors.cyan,
    OrderStatus.inTransit => StatusCircleColors.indigo,
    OrderStatus.outForDelivery => StatusCircleColors.amber,
    OrderStatus.delivered => StatusCircleColors.teal,
    OrderStatus.partiallyDelivered => StatusCircleColors.blue,
    OrderStatus.failedToDeliver => StatusCircleColors.crimson,
    OrderStatus.rescheduled => StatusCircleColors.pink,
    OrderStatus.cancelled => StatusCircleColors.red,
  };

  /// Colour family for status chips in lists.
  StatusTone get tone => switch (this) {
    OrderStatus.draft || OrderStatus.unknown => StatusTone.neutral,
    OrderStatus.confirmed || OrderStatus.pickupRiderAssigned => StatusTone.info,
    OrderStatus.pickedUp ||
    OrderStatus.receivedOriginWarehouse ||
    OrderStatus.inTransit ||
    OrderStatus.receivedDestinationWarehouse ||
    OrderStatus.outForDelivery => StatusTone.progress,
    OrderStatus.delivered => StatusTone.success,
    OrderStatus.partiallyDelivered ||
    OrderStatus.rescheduled => StatusTone.warning,
    OrderStatus.failedToDeliver || OrderStatus.cancelled => StatusTone.danger,
  };
}

/// The coloured circle with the status glyph, as on Status Statistics.
class StatusCircle extends StatelessWidget {
  /// Creates the circle for [status] at [size].
  const StatusCircle({super.key, required this.status, required this.size});

  /// Which status to draw.
  final OrderStatus status;

  /// Diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: status.circleColor,
        shape: BoxShape.circle,
      ),
      child: Icon(status.icon, color: AppColors.onPrimary, size: size * 0.55),
    );
  }
}
