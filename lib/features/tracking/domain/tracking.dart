import 'package:equatable/equatable.dart';

import '../../orders/domain/order_status.dart';
import 'geo_point.dart';

/// A named place on the map: the pickup store or the customer.
class TrackingPlace extends Equatable {
  /// Creates a place.
  const TrackingPlace({required this.name, required this.point});

  /// Shown on the marker, e.g. "Iphone Store, Colombo 03".
  final String name;

  /// Where it is.
  final GeoPoint point;

  @override
  List<Object?> get props => [name, point];
}

/// One step the parcel has passed, with where it happened.
class TrackingCheckpoint extends Equatable {
  /// Creates a checkpoint.
  const TrackingCheckpoint({
    required this.status,
    required this.label,
    required this.at,
    required this.point,
  });

  /// The status reached.
  final OrderStatus status;

  /// Short label from the API, e.g. "At origin warehouse".
  final String label;

  /// When, in UTC.
  final DateTime at;

  /// Where.
  final GeoPoint point;

  @override
  List<Object?> get props => [status, label, at, point];
}

/// `GET /v1/orders/{id}/tracking`: the route and where the parcel is on it.
class Tracking extends Equatable {
  /// Creates tracking data.
  const Tracking({
    required this.route,
    required this.origin,
    required this.destination,
    required this.riderProgress,
    required this.riderPosition,
    required this.checkpoints,
    this.riderName,
    this.eta,
  });

  /// The road from the pickup store to the customer, in order.
  final List<GeoPoint> route;

  /// The pickup store.
  final TrackingPlace origin;

  /// The customer.
  final TrackingPlace destination;

  /// How far along [route] the rider is, by distance, from 0 to 1.
  final double riderProgress;

  /// Where the rider is: the point at [riderProgress] on [route].
  final GeoPoint riderPosition;

  /// Who is carrying it, if known.
  final String? riderName;

  /// Steps passed, newest first.
  final List<TrackingCheckpoint> checkpoints;

  /// Expected arrival in UTC; null once delivered, failed or rescheduled.
  final DateTime? eta;

  /// The newest checkpoint's status, or null without checkpoints.
  OrderStatus? get latestStatus =>
      checkpoints.isEmpty ? null : checkpoints.first.status;

  @override
  List<Object?> get props => [
    route,
    origin,
    destination,
    riderProgress,
    riderPosition,
    riderName,
    checkpoints,
    eta,
  ];
}
