import 'package:dio/dio.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/network/api_reader.dart';
import '../../orders/data/order_remote_data_source.dart';
import 'tracking_dto.dart';

/// Reads `GET /v1/orders/{id}/tracking`.
///
/// Throws only [AppException]s: a 404 (not picked up yet) becomes
/// [NotFoundException].
abstract interface class TrackingRemoteDataSource {
  /// Tracking of order [id].
  Future<TrackingDto> fetchTracking(String id);
}

/// [TrackingRemoteDataSource] over the app's [Dio].
class DioTrackingRemoteDataSource implements TrackingRemoteDataSource {
  /// Creates the data source.
  DioTrackingRemoteDataSource(Dio dio) : _api = ApiReader(dio);

  final ApiReader _api;

  /// Path of order [id]'s tracking.
  static String trackingPath(String id) =>
      '${DioOrderRemoteDataSource.orderPath(id)}/tracking';

  @override
  Future<TrackingDto> fetchTracking(String id) async {
    final path = trackingPath(id);
    final body = await _api.get(path);
    return ApiReader.parse(
      path,
      () => TrackingDto.fromJson(ApiReader.object(body['data'])),
    );
  }
}
