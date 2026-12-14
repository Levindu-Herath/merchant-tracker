import 'package:equatable/equatable.dart';

/// A latitude and longitude in degrees. Pure Dart, so the route maths does
/// not depend on a map package.
class GeoPoint extends Equatable {
  /// Creates a point.
  const GeoPoint(this.lat, this.lng);

  /// Latitude in degrees.
  final double lat;

  /// Longitude in degrees.
  final double lng;

  @override
  List<Object?> get props => [lat, lng];

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}
