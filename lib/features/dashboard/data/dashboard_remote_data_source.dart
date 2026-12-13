import 'package:dio/dio.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../../core/error/exceptions.dart';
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
  DioDashboardRemoteDataSource(this._dio);

  final Dio _dio;

  /// Path of the Dashboard summary.
  static const summaryPath = '/v1/dashboard/summary';

  /// Path of the status summary.
  static const statusSummaryPath = '/v1/orders/status-summary';

  @override
  Future<DashboardSummaryDto> fetchSummary() async {
    final data = await _getData(summaryPath);
    return _parse(summaryPath, () {
      if (data is! Map<String, dynamic>) {
        throw FormatException('Expected an object, got ${data.runtimeType}');
      }
      return DashboardSummaryDto.fromJson(data);
    });
  }

  @override
  Future<List<StatusSummaryDto>> fetchStatusSummary() async {
    final data = await _getData(statusSummaryPath);
    return _parse(statusSummaryPath, () {
      if (data is! List) {
        throw FormatException('Expected a list, got ${data.runtimeType}');
      }
      return [
        for (final item in data)
          StatusSummaryDto.fromJson(item as Map<String, dynamic>),
      ];
    });
  }

  /// GETs [path] and returns the `data` field of the response envelope.
  Future<Object?> _getData(String path) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(path);
    } on DioException catch (e) {
      throw e.error is AppException
          ? e.error! as AppException
          : BadResponseException('GET $path (${e.type.name})');
    }
    final body = response.data;
    if (body is! Map<String, dynamic> || !body.containsKey('data')) {
      throw BadResponseException('GET $path: no data envelope');
    }
    return body['data'];
  }

  /// Runs [parse] and turns any shape error into [BadResponseException].
  T _parse<T>(String path, T Function() parse) {
    try {
      return parse();
    } on CheckedFromJsonException catch (e) {
      throw BadResponseException('GET $path: ${e.key} ${e.message}');
    } on FormatException catch (e) {
      throw BadResponseException('GET $path: ${e.message}');
    } on TypeError catch (e) {
      throw BadResponseException('GET $path: $e');
    }
  }
}
