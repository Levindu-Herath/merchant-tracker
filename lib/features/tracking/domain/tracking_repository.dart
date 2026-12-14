import '../../../core/error/result.dart';
import 'tracking.dart';

/// Tracking data from the REST mock. Never throws.
abstract interface class TrackingRepository {
  /// Tracking of order [id]. `Ok(null)` means it is not tracked yet: the
  /// API answers 404 until the parcel is picked up.
  Future<Result<Tracking?>> getTracking(String id);
}
