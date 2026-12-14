import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/tracking/domain/geo_point.dart';
import 'package:merchant_tracker/features/tracking/domain/tracking.dart';

/// The JSON body of `GET /v1/orders/CF0004214/tracking`, trimmed: an
/// in-transit order from the seed.
Map<String, dynamic> trackingJson() => {
  'routeKm': 145.4,
  'route': [
    {'lat': 6.9046, 'lng': 79.8535},
    {'lat': 6.9606, 'lng': 79.882},
    {'lat': 7.4863, 'lng': 80.3647},
    {'lat': 7.87333, 'lng': 80.6514},
  ],
  'origin': {'name': 'Iphone Store, Colombo 03', 'lat': 6.9046, 'lng': 79.8535},
  'destination': {
    'name': '94, Market Road, Dambulla',
    'lat': 7.87333,
    'lng': 80.6514,
  },
  'riderProgress': 0.583,
  'riderPosition': {'lat': 7.4, 'lng': 80.29},
  'rider': {'name': 'Rifkhan Ahamed'},
  'checkpoints': [
    {
      'status': 'received_origin_warehouse',
      'label': 'At origin warehouse',
      'at': '2026-12-12T21:21:53Z',
      'lat': 6.9606,
      'lng': 79.882,
    },
    {
      'status': 'in_transit',
      'label': 'In transit',
      'at': '2026-12-13T00:16:00Z',
      'lat': 6.9606,
      'lng': 79.882,
    },
    {
      'status': 'picked_up',
      'label': 'Picked up',
      'at': '2026-12-12T19:55:12Z',
      'lat': 6.9046,
      'lng': 79.8535,
    },
  ],
  'eta': '2026-12-13T06:38:01Z',
};

/// [trackingJson] as an entity, checkpoints newest first.
Tracking testTracking({
  double riderProgress = 0.583,
  DateTime? eta,
  bool withEta = true,
}) => Tracking(
  route: const [
    GeoPoint(6.9046, 79.8535),
    GeoPoint(6.9606, 79.882),
    GeoPoint(7.4863, 80.3647),
    GeoPoint(7.87333, 80.6514),
  ],
  origin: const TrackingPlace(
    name: 'Iphone Store, Colombo 03',
    point: GeoPoint(6.9046, 79.8535),
  ),
  destination: const TrackingPlace(
    name: '94, Market Road, Dambulla',
    point: GeoPoint(7.87333, 80.6514),
  ),
  riderProgress: riderProgress,
  riderPosition: const GeoPoint(7.4, 80.29),
  riderName: 'Rifkhan Ahamed',
  checkpoints: [
    TrackingCheckpoint(
      status: OrderStatus.inTransit,
      label: 'In transit',
      at: DateTime.utc(2026, 12, 13, 0, 16),
      point: const GeoPoint(6.9606, 79.882),
    ),
    TrackingCheckpoint(
      status: OrderStatus.receivedOriginWarehouse,
      label: 'At origin warehouse',
      at: DateTime.utc(2026, 12, 12, 21, 21, 53),
      point: const GeoPoint(6.9606, 79.882),
    ),
    TrackingCheckpoint(
      status: OrderStatus.pickedUp,
      label: 'Picked up',
      at: DateTime.utc(2026, 12, 12, 19, 55, 12),
      point: const GeoPoint(6.9046, 79.8535),
    ),
  ],
  eta: withEta ? eta ?? DateTime.utc(2026, 12, 13, 6, 38, 1) : null,
);
