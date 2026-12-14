import 'dart:math' as math;

import '../../orders/domain/order_status.dart';
import 'geo_point.dart';
import 'tracking.dart';

/// Route maths for the tracking map. Pure Dart. Fractions are by distance
/// along the route, as the API's `riderProgress` is.

const _earthRadiusKm = 6371.0;

/// Great-circle distance between [a] and [b], in kilometres.
double distanceKm(GeoPoint a, GeoPoint b) {
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.lat)) *
          math.cos(rad(b.lat)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * _earthRadiusKm * math.asin(math.min(1, math.sqrt(h)));
}

/// Total length of [route], in kilometres.
double routeLengthKm(List<GeoPoint> route) {
  var total = 0.0;
  for (var i = 1; i < route.length; i++) {
    total += distanceKm(route[i - 1], route[i]);
  }
  return total;
}

/// The point [fraction] of the way along [route], clamped to 0..1. Null for
/// an empty route.
GeoPoint? pointAt(List<GeoPoint> route, double fraction) {
  if (route.isEmpty) return null;
  return _locate(route, fraction).point;
}

/// [route] cut at [fraction]: the part travelled and the part remaining.
/// Both include the cut point, so drawn together they join up.
RouteSplit splitRoute(List<GeoPoint> route, double fraction) {
  if (route.isEmpty) return const RouteSplit([], []);
  if (route.length == 1) return RouteSplit([route.first], [route.first]);
  final at = _locate(route, fraction);
  return RouteSplit(
    [...route.sublist(0, at.segment + 1), at.point],
    [at.point, ...route.sublist(at.segment + 1)],
  );
}

/// How far along [route] its vertex nearest to [point] is, from 0 to 1.
/// Used to place checkpoints, which sit on or next to the route.
double fractionAlong(List<GeoPoint> route, GeoPoint point) {
  if (route.length < 2) return 0;
  var nearest = 0;
  var best = double.infinity;
  for (var i = 0; i < route.length; i++) {
    final d = distanceKm(route[i], point);
    if (d < best) {
      best = d;
      nearest = i;
    }
  }
  final total = routeLengthKm(route);
  if (total == 0) return 0;
  return routeLengthKm(route.sublist(0, nearest + 1)) / total;
}

/// Two halves of a route.
class RouteSplit {
  /// Creates a split.
  const RouteSplit(this.travelled, this.remaining);

  /// From the start to the cut point.
  final List<GeoPoint> travelled;

  /// From the cut point to the end.
  final List<GeoPoint> remaining;
}

/// Which segment holds [fraction] of [route], and the exact point.
({int segment, GeoPoint point}) _locate(List<GeoPoint> route, double fraction) {
  final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
  if (route.length == 1) return (segment: 0, point: route.first);
  final total = routeLengthKm(route);
  if (total == 0 || f == 0) return (segment: 0, point: route.first);
  final target = total * f;
  var walked = 0.0;
  for (var i = 0; i < route.length - 1; i++) {
    final a = route[i];
    final b = route[i + 1];
    final length = distanceKm(a, b);
    if (walked + length >= target) {
      final t = length == 0 ? 0.0 : (target - walked) / length;
      return (
        segment: i,
        point: GeoPoint(
          a.lat + (b.lat - a.lat) * t,
          a.lng + (b.lng - a.lng) * t,
        ),
      );
    }
    walked += length;
  }
  return (segment: route.length - 2, point: route.last);
}

/// How the rider marker behaves for an order status.
enum RiderMotion {
  /// On the road: drifts gently toward the next checkpoint (simulated).
  moving,

  /// Stopped where the API puts it: failed delivery or rescheduled.
  holding,

  /// At the customer: delivered or partially delivered.
  arrived,
}

/// The rider's behaviour for [status].
RiderMotion riderMotionFor(OrderStatus status) => switch (status) {
  OrderStatus.pickedUp ||
  OrderStatus.receivedOriginWarehouse ||
  OrderStatus.inTransit ||
  OrderStatus.receivedDestinationWarehouse ||
  OrderStatus.outForDelivery => RiderMotion.moving,
  OrderStatus.delivered ||
  OrderStatus.partiallyDelivered => RiderMotion.arrived,
  OrderStatus.failedToDeliver ||
  OrderStatus.rescheduled ||
  OrderStatus.draft ||
  OrderStatus.confirmed ||
  OrderStatus.pickupRiderAssigned ||
  OrderStatus.cancelled ||
  OrderStatus.unknown => RiderMotion.holding,
};

/// Where the simulated rider drifts to, as a fraction of the route: part of
/// the way from [progress] to the next of [stops] (fractions of the hubs
/// and the customer at 1). It covers [share] of that gap, so the rider
/// never reaches a checkpoint it has not been scanned at, and always stops
/// short of the customer.
double simulatedTarget(
  double progress,
  Iterable<double> stops, {
  double share = 0.4,
}) {
  final ahead = [
    for (final stop in stops)
      if (stop > progress + 0.001) stop,
  ]..sort();
  final next = ahead.isEmpty ? 1.0 : ahead.first;
  return (progress + (next - progress) * share).clamp(progress, 1.0);
}

/// Colombo Central Hub, which every route passes through. Its checkpoint
/// only appears once the parcel arrives there, so this places the marker
/// before then.
const colomboCentralHub = GeoPoint(6.9606, 79.882);

/// A warehouse on the map.
class HubStop {
  /// Creates a hub stop.
  const HubStop({required this.name, required this.point});

  /// "Colombo Central Hub" or "Destination hub".
  final String name;

  /// Where it is.
  final GeoPoint point;
}

/// The hubs to mark: Colombo Central Hub, and the destination hub once a
/// checkpoint names it. A Colombo delivery uses one hub for both, so it is
/// marked once.
List<HubStop> hubStops(Tracking tracking) {
  GeoPoint? at(Set<OrderStatus> statuses) {
    for (final checkpoint in tracking.checkpoints) {
      if (statuses.contains(checkpoint.status)) return checkpoint.point;
    }
    return null;
  }

  final origin =
      at({OrderStatus.receivedOriginWarehouse, OrderStatus.inTransit}) ??
      colomboCentralHub;
  final destination = at({
    OrderStatus.receivedDestinationWarehouse,
    OrderStatus.outForDelivery,
  });
  return [
    HubStop(name: 'Colombo Central Hub', point: origin),
    if (destination != null && destination != origin)
      HubStop(name: 'Destination hub', point: destination),
  ];
}
