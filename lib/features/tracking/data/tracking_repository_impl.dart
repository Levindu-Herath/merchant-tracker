import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/tracking.dart';
import '../domain/tracking_repository.dart';
import 'tracking_remote_data_source.dart';

/// [TrackingRepository] over the REST mock. Never throws.
class TrackingRepositoryImpl implements TrackingRepository {
  /// Creates the repository.
  TrackingRepositoryImpl(this._remote);

  final TrackingRemoteDataSource _remote;

  @override
  Future<Result<Tracking?>> getTracking(String id) async {
    try {
      return Ok((await _remote.fetchTracking(id)).toEntity());
    } on NotFoundException {
      // Expected until the parcel is picked up.
      return const Ok(null);
    } catch (e, s) {
      AppLogger.error(
        'Tracking getTracking failed',
        error: e,
        stackTrace: s,
        name: 'tracking',
      );
      return Err(Failure.fromException(e));
    }
  }
}
