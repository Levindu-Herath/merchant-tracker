import 'package:json_annotation/json_annotation.dart';

import '../../orders/domain/order_status.dart';
import '../domain/status_summary.dart';

part 'status_summary_dto.g.dart';

/// JSON shape of one item in `GET /v1/orders/status-summary` `data`.
@JsonSerializable(checked: true, createToJson: false)
class StatusSummaryDto {
  /// Creates the DTO.
  const StatusSummaryDto({
    required this.status,
    required this.count,
    required this.deliveryChargeCents,
    required this.ratio,
  });

  /// Parses one item. Throws [CheckedFromJsonException] on a missing or
  /// mistyped field.
  factory StatusSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$StatusSummaryDtoFromJson(json);

  /// API status code, such as `in_transit`.
  final String status;

  /// Number of orders.
  final int count;

  /// Delivery charges, in cents.
  final int deliveryChargeCents;

  /// Share of all orders. JSON may send `0` or `1` as an int.
  final double ratio;

  /// Maps to the domain entity. An unknown code becomes
  /// [OrderStatus.unknown]; the ratio is kept within 0 to 1.
  StatusSummary toEntity() => StatusSummary(
    status: OrderStatus.fromCode(status),
    count: count,
    deliveryChargeCents: deliveryChargeCents,
    ratio: ratio.clamp(0, 1).toDouble(),
  );
}
