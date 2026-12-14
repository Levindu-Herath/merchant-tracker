import 'package:json_annotation/json_annotation.dart';

import '../../orders/domain/order_status.dart';
import '../domain/geo_point.dart';
import '../domain/tracking.dart';

part 'tracking_dto.g.dart';

// JSON shape of `GET /v1/orders/{id}/tracking`. Parsed with
// `checked: true`, so a missing or mistyped field fails with its key.
// Unknown status codes become `unknown`; dates are kept in UTC.

/// `{ "lat": 6.9, "lng": 79.8 }`.
@JsonSerializable(checked: true, createToJson: false)
class GeoPointDto {
  /// Creates the DTO.
  const GeoPointDto({required this.lat, required this.lng});

  /// Parses a point.
  factory GeoPointDto.fromJson(Map<String, dynamic> json) =>
      _$GeoPointDtoFromJson(json);

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lng;

  /// Maps to the domain point.
  GeoPoint toEntity() => GeoPoint(lat, lng);
}

/// `{ "name": "...", "lat": 6.9, "lng": 79.8 }`: the store or the customer.
@JsonSerializable(checked: true, createToJson: false)
class TrackingPlaceDto {
  /// Creates the DTO.
  const TrackingPlaceDto({
    required this.name,
    required this.lat,
    required this.lng,
  });

  /// Parses a place.
  factory TrackingPlaceDto.fromJson(Map<String, dynamic> json) =>
      _$TrackingPlaceDtoFromJson(json);

  /// Name or address.
  final String name;

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lng;

  /// Maps to the domain place.
  TrackingPlace toEntity() =>
      TrackingPlace(name: name, point: GeoPoint(lat, lng));
}

/// The rider: `{ "name": "..." }`.
@JsonSerializable(checked: true, createToJson: false)
class RiderDto {
  /// Creates the DTO.
  const RiderDto({this.name});

  /// Parses the rider.
  factory RiderDto.fromJson(Map<String, dynamic> json) =>
      _$RiderDtoFromJson(json);

  /// Full name, if known.
  final String? name;
}

/// One checkpoint.
@JsonSerializable(checked: true, createToJson: false)
class TrackingCheckpointDto {
  /// Creates the DTO.
  const TrackingCheckpointDto({
    required this.status,
    required this.label,
    required this.at,
    required this.lat,
    required this.lng,
  });

  /// Parses a checkpoint.
  factory TrackingCheckpointDto.fromJson(Map<String, dynamic> json) =>
      _$TrackingCheckpointDtoFromJson(json);

  /// API status code.
  final String status;

  /// Short label.
  final String label;

  /// When.
  final DateTime at;

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lng;

  /// Maps to the domain checkpoint.
  TrackingCheckpoint toEntity() => TrackingCheckpoint(
    status: OrderStatus.fromCode(status),
    label: label,
    at: at.toUtc(),
    point: GeoPoint(lat, lng),
  );
}

/// The whole tracking body.
@JsonSerializable(checked: true, createToJson: false)
class TrackingDto {
  /// Creates the DTO.
  const TrackingDto({
    required this.route,
    required this.origin,
    required this.destination,
    required this.riderProgress,
    required this.riderPosition,
    required this.checkpoints,
    this.rider,
    this.eta,
  });

  /// Parses the body's `data`.
  factory TrackingDto.fromJson(Map<String, dynamic> json) =>
      _$TrackingDtoFromJson(json);

  /// Route points, start to end.
  final List<GeoPointDto> route;

  /// Pickup store.
  final TrackingPlaceDto origin;

  /// Customer.
  final TrackingPlaceDto destination;

  /// 0 to 1 along the route.
  final double riderProgress;

  /// Where the rider is.
  final GeoPointDto riderPosition;

  /// Who is carrying it.
  final RiderDto? rider;

  /// Steps passed, as sent.
  final List<TrackingCheckpointDto> checkpoints;

  /// Expected arrival, or null.
  final DateTime? eta;

  /// Maps to the domain entity, with checkpoints newest first and the
  /// progress clamped to 0..1.
  Tracking toEntity() => Tracking(
    route: [for (final point in route) point.toEntity()],
    origin: origin.toEntity(),
    destination: destination.toEntity(),
    riderProgress: riderProgress.clamp(0.0, 1.0),
    riderPosition: riderPosition.toEntity(),
    riderName: rider?.name,
    checkpoints: [for (final c in checkpoints) c.toEntity()]
      ..sort((a, b) => b.at.compareTo(a.at)),
    eta: eta?.toUtc(),
  );
}
