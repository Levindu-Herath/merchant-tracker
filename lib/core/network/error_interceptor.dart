import 'package:dio/dio.dart';

import '../error/exceptions.dart';

/// Turns every [DioException] into an [AppException], stored in
/// [DioException.error], so repositories only deal with app types.
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err.copyWith(error: mapDioException(err)));
  }

  /// Maps a Dio error to the matching [AppException].
  static AppException mapDioException(DioException err) {
    final detail = '${err.requestOptions.method} ${err.requestOptions.path}';
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return RequestTimeoutException(detail);
      case DioExceptionType.connectionError:
        return NoConnectionException(detail);
      case DioExceptionType.badResponse:
        final code = err.response?.statusCode ?? 0;
        return switch (code) {
          401 => UnauthorizedException(detail),
          403 => ForbiddenException(detail),
          404 => NotFoundException(detail),
          409 => ConflictException(detail),
          >= 500 => ServerException('$detail -> $code'),
          _ => BadResponseException('$detail -> $code'),
        };
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        return BadResponseException('$detail (${err.type.name})');
    }
  }
}
