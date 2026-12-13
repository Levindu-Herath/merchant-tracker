import '../../../core/error/failures.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/logger.dart';
import '../domain/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';
import '../domain/status_summary.dart';
import 'dashboard_remote_data_source.dart';

/// [DashboardRepository] over the REST mock. Catches everything and returns
/// a [Failure].
class DashboardRepositoryImpl implements DashboardRepository {
  /// Creates the repository.
  DashboardRepositoryImpl(this._remote);

  final DashboardRemoteDataSource _remote;

  @override
  Future<Result<DashboardSummary>> getSummary() => _guard(
    'getSummary',
    () async => (await _remote.fetchSummary()).toEntity(),
  );

  @override
  Future<Result<List<StatusSummary>>> getStatusSummary() => _guard(
    'getStatusSummary',
    () async => [
      for (final dto in await _remote.fetchStatusSummary()) dto.toEntity(),
    ],
  );

  Future<Result<T>> _guard<T>(String op, Future<T> Function() run) async {
    try {
      return Ok(await run());
    } catch (e, s) {
      AppLogger.error(
        'Dashboard $op failed',
        error: e,
        stackTrace: s,
        name: 'dashboard',
      );
      return Err(Failure.fromException(e));
    }
  }
}
