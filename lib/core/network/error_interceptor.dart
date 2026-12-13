import 'dart:io';

import 'package:dio/dio.dart';

import '../error/exceptions.dart';

/// Turns every [DioException] into an [AppException], stored in
/// [DioException.error], so repositories only deal with app types.
///
/// It also rejects a successful response whose body should be JSON but is
/// not (for example a captive-portal HTML page), so bad JSON is reported the
/// same way whether Dio or the server caused it.
class ErrorInterceptor extends Interceptor {
  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final data = response.data;
    final expectsJson =
        response.requestOptions.responseType == ResponseType.json;
    if (expectsJson && data is String && data.trim().isNotEmpty) {
      handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          error: const FormatException('Response body is not JSON'),
        ),
        true,
      );
      return;
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err.copyWith(error: mapDioException(err)));
  }

  /// Maps a Dio error to the matching [AppException].
  ///
  /// When the body holds the API error envelope
  /// `{ "error": { "code", "message" } }`, its code is kept on the exception
  /// and its message goes into the debug detail. Neither is shown to users.
  static AppException mapDioException(DioException err) {
    if (err.error case final AppException mapped) return mapped;

    final request = '${err.requestOptions.method} ${err.requestOptions.path}';
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return RequestTimeoutException(request);
      case DioExceptionType.connectionError:
        return NoConnectionException(request);
      case DioExceptionType.badResponse:
        final status = err.response?.statusCode ?? 0;
        final body = ApiErrorBody.tryParse(err.response?.data);
        final detail = ['$request -> $status', ?body?.message].join(': ');
        final code = body?.code;
        return switch (status) {
          401 => UnauthorizedException(detail, code),
          403 => ForbiddenException(detail, code),
          404 => NotFoundException(detail, code),
          409 => ConflictException(detail, code),
          >= 500 => ServerException(detail, code),
          _ => BadResponseException(detail, code),
        };
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        return switch (err.error) {
          SocketException() ||
          HttpException() => NoConnectionException('$request (${err.error})'),
          FormatException() => BadResponseException('$request (bad JSON)'),
          _ => BadResponseException('$request (${err.type.name})'),
        };
    }
  }
}

/// The API error envelope: `{ "error": { "code": ..., "message": ... } }`.
class ApiErrorBody {
  /// Creates a parsed envelope.
  const ApiErrorBody({this.code, this.message});

  /// Machine code, such as `ORDER_NOT_FOUND`.
  final String? code;

  /// Server message, for logs only.
  final String? message;

  /// Reads the envelope from a decoded body, or returns null when the body
  /// does not have one.
  static ApiErrorBody? tryParse(Object? data) {
    if (data case {'error': final Map<dynamic, dynamic> error}) {
      final code = error['code'];
      final message = error['message'];
      if (code is! String && message is! String) return null;
      return ApiErrorBody(
        code: code is String ? code : null,
        message: message is String ? message : null,
      );
    }
    return null;
  }
}
