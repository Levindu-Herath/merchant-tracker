import 'package:dio/dio.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/network/api_reader.dart';
import 'dashboard_summary_dto.dart';
import 'status_summary_dto.dart';

/// Reads the Dashboard endpoints of the REST mock.
///
/// Throws only [AppException]s: network errors come mapped from the
/// `ErrorInterceptor`, and a body that does not match the contract becomes
/// [BadResponseException].
abstract interface class DashboardRemoteDataSource {
  /// `GET /v1/dashboard/summary`.
  Future<DashboardSummaryDto> fetchSummary();

  /// `GET /v1/orders/status-summary`.
  Future<List<StatusSummaryDto>> fetchStatusSummary();
}

/// [DashboardRemoteDataSource] over the app's [Dio].
class DioDashboardRemoteDataSource implements DashboardRemoteDataSource {
  /// Creates the data source.
  DioDashboardRemoteDataSource(Dio dio) : _api = ApiReader(dio);

  final ApiReader _api;

  /// Path of the Dashboard summary.
  static const summaryPath = '/v1/dashboard/summary';

  /// Path of the status summary.
  static const statusSummaryPath = '/v1/orders/status-summary';

  @override
  Future<DashboardSummaryDto> fetchSummary() async {
    final body = await _api.get(summaryPath);
    return ApiReader.parse(
      summaryPath,
      () => DashboardSummaryDto.fromJson(ApiReader.object(body['data'])),
    );
  }

  @override
  Future<List<StatusSummaryDto>> fetchStatusSummary() async {
    final body = await _api.get(statusSummaryPath);
    return ApiReader.parse(statusSummaryPath, () {
      return [
        for (final item in ApiReader.objects(body['data']))
          StatusSummaryDto.fromJson(item),
      ];
    });
  }
}
