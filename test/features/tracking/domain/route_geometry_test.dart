import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/tracking/domain/geo_point.dart';
import 'package:merchant_tracker/features/tracking/domain/route_geometry.dart';

import '../tracking_fixtures.dart';

/// Matches a point within about a metre.
Matcher near(GeoPoint expected) => isA<GeoPoint>()
    .having((p) => p.lat, 'lat', closeTo(expected.lat, 1e-5))
    .having((p) => p.lng, 'lng', closeTo(expected.lng, 1e-5));

void main() {
  // Three points on the equator, 1 degree apart: two equal segments.
  const a = GeoPoint(0, 0);
  const b = GeoPoint(0, 1);
  const c = GeoPoint(0, 2);
  const route = [a, b, c];

  group('distance', () {
    test('one degree on the equator is about 111 km', () {
      expect(distanceKm(a, b), closeTo(111.19, 0.01));
      expect(routeLengthKm(route), closeTo(222.39, 0.01));
      expect(routeLengthKm(const []), 0);
    });
  });

  group('pointAt', () {
    test('start, middle and end', () {
      expect(pointAt(route, 0), near(a));
      expect(pointAt(route, 0.5), near(b));
      expect(pointAt(route, 1), near(c));
    });

    test('inside a segment', () {
      expect(pointAt(route, 0.25), near(const GeoPoint(0, 0.5)));
      expect(pointAt(route, 0.75), near(const GeoPoint(0, 1.5)));
    });

    test('fractions outside 0..1 are clamped', () {
      expect(pointAt(route, -0.3), near(a));
      expect(pointAt(route, 1.7), near(c));
    });

    test('an empty route has no point; one point is itself', () {
      expect(pointAt(const [], 0.5), isNull);
      expect(pointAt(const [b], 0.5), near(b));
    });

    test('is by distance, not by point count', () {
      // A short first segment and a long second one.
      const uneven = [GeoPoint(0, 0), GeoPoint(0, 0.5), GeoPoint(0, 2)];
      expect(pointAt(uneven, 0.5), near(const GeoPoint(0, 1)));
    });
  });

  group('splitRoute', () {
    test('at the start: nothing travelled', () {
      final split = splitRoute(route, 0);
      expect(split.travelled, [near(a), near(a)]);
      expect(split.remaining, [near(a), near(b), near(c)]);
    });

    test('in the middle of a segment: both halves share the cut point', () {
      final split = splitRoute(route, 0.25);
      const cut = GeoPoint(0, 0.5);
      expect(split.travelled, [near(a), near(cut)]);
      expect(split.remaining, [near(cut), near(b), near(c)]);
    });

    test('exactly on a vertex', () {
      final split = splitRoute(route, 0.5);
      expect(split.travelled.last, near(b));
      expect(split.remaining.first, near(b));
      expect(split.remaining.last, near(c));
    });

    test('at the end: nothing remaining', () {
      final split = splitRoute(route, 1);
      expect(split.travelled.first, near(a));
      expect(split.travelled.last, near(c));
      expect(split.remaining, [near(c), near(c)]);
    });

    test('an empty route splits into two empty parts', () {
      final split = splitRoute(const [], 0.5);
      expect(split.travelled, isEmpty);
      expect(split.remaining, isEmpty);
    });

    test('the halves add up to the whole route', () {
      final real = testTracking().route;
      for (final f in [0.1, 0.33, 0.583, 0.9]) {
        final split = splitRoute(real, f);
        expect(
          routeLengthKm(split.travelled) + routeLengthKm(split.remaining),
          // Within a metre: the cut is interpolated in degrees.
          closeTo(routeLengthKm(real), 1e-3),
        );
        expect(
          routeLengthKm(split.travelled) / routeLengthKm(real),
          closeTo(f, 1e-4),
        );
      }
    });
  });

  group('fractionAlong', () {
    test('places points at their nearest vertex', () {
      expect(fractionAlong(route, a), 0);
      expect(fractionAlong(route, const GeoPoint(0.01, 1)), closeTo(0.5, 1e-9));
      expect(fractionAlong(route, c), closeTo(1, 1e-9));
      expect(fractionAlong(const [], a), 0);
    });
  });

  group('simulatedTarget', () {
    test('drifts part of the way to the next stop', () {
      expect(simulatedTarget(0.5, [0.3, 0.9, 1]), closeTo(0.66, 1e-9));
    });

    test('with only the customer ahead, stops short of it', () {
      final target = simulatedTarget(0.95, [0.1, 0.4, 1]);
      expect(target, greaterThan(0.95));
      expect(target, lessThan(1));
    });

    test('with no stops, heads for the customer but stops short', () {
      expect(simulatedTarget(0.5, const []), closeTo(0.7, 1e-9));
    });
  });

  test('rider motion per status', () {
    for (final s in [
      OrderStatus.pickedUp,
      OrderStatus.receivedOriginWarehouse,
      OrderStatus.inTransit,
      OrderStatus.receivedDestinationWarehouse,
      OrderStatus.outForDelivery,
    ]) {
      expect(riderMotionFor(s), RiderMotion.moving, reason: s.name);
    }
    expect(riderMotionFor(OrderStatus.delivered), RiderMotion.arrived);
    expect(riderMotionFor(OrderStatus.partiallyDelivered), RiderMotion.arrived);
    expect(riderMotionFor(OrderStatus.failedToDeliver), RiderMotion.holding);
    expect(riderMotionFor(OrderStatus.rescheduled), RiderMotion.holding);
  });

  group('hubStops', () {
    test('uses the checkpoint for Colombo Central Hub', () {
      final hubs = hubStops(testTracking());
      expect(hubs.map((h) => h.name), ['Colombo Central Hub']);
      expect(hubs.single.point, const GeoPoint(6.9606, 79.882));
    });
  });
}
