import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/network/error_interceptor.dart';

/// Answers every request with one canned response, or throws [error].
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({
    this.status = 200,
    this.body = '{"data":{}}',
    this.contentType = Headers.jsonContentType,
    this.error,
  });

  final int status;
  final String body;
  final String contentType;
  final Object? error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (error case final Object e) throw e;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _notFoundBody =
    '{"error":{"code":"ORDER_NOT_FOUND","message":"Order CF0009999 was not found."}}';

void main() {
  /// Sends one GET through a Dio that has only the [ErrorInterceptor] and
  /// returns the [AppException] it produced.
  Future<AppException> mapped(_FakeAdapter adapter) async {
    final dio = Dio(BaseOptions(baseUrl: 'https://mock.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(ErrorInterceptor());
    try {
      await dio.get<Object?>('/v1/orders/CF0009999');
    } on DioException catch (e) {
      expect(e.error, isA<AppException>());
      return e.error! as AppException;
    }
    fail('Expected the request to fail');
  }

  DioException ofType(DioExceptionType type, {Object? error}) => DioException(
    requestOptions: RequestOptions(path: '/v1/dashboard/summary'),
    type: type,
    error: error,
  );

  group('transport errors', () {
    test('connection error is no connection', () {
      expect(
        ErrorInterceptor.mapDioException(
          ofType(DioExceptionType.connectionError),
        ),
        isA<NoConnectionException>(),
      );
    });

    test('a socket error Dio reports as unknown is no connection', () async {
      expect(
        await mapped(_FakeAdapter(error: const SocketException('down'))),
        isA<NoConnectionException>(),
      );
    });

    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.transformTimeout,
    ]) {
      test('${type.name} is a timeout', () {
        expect(
          ErrorInterceptor.mapDioException(ofType(type)),
          isA<RequestTimeoutException>(),
        );
      });
    }
  });

  group('status codes', () {
    final cases = <int, TypeMatcher<AppException>>{
      401: isA<UnauthorizedException>(),
      403: isA<ForbiddenException>(),
      404: isA<NotFoundException>(),
      409: isA<ConflictException>(),
      500: isA<ServerException>(),
      502: isA<ServerException>(),
      503: isA<ServerException>(),
      418: isA<BadResponseException>(),
    };
    cases.forEach((status, matcher) {
      test('$status', () async {
        expect(await mapped(_FakeAdapter(status: status, body: '{}')), matcher);
      });
    });
  });

  group('error envelope', () {
    test('code is kept and the message goes to the debug detail', () async {
      final error = await mapped(
        _FakeAdapter(status: 404, body: _notFoundBody),
      );

      expect(error, isA<NotFoundException>());
      expect(error.code, 'ORDER_NOT_FOUND');
      expect(error.debugMessage, contains('Order CF0009999 was not found.'));
      expect(error.debugMessage, contains('GET /v1/orders/CF0009999 -> 404'));
    });

    test('a 5xx with an envelope is still a server error', () async {
      final error = await mapped(
        _FakeAdapter(
          status: 500,
          body: '{"error":{"code":"INTERNAL","message":"Boom"}}',
        ),
      );

      expect(error, isA<ServerException>());
      expect(error.code, 'INTERNAL');
    });

    test('no envelope, no code', () async {
      final error = await mapped(
        _FakeAdapter(
          status: 500,
          body: 'Bad gateway',
          contentType: 'text/plain',
        ),
      );

      expect(error, isA<ServerException>());
      expect(error.code, isNull);
    });

    test('tryParse ignores bodies that are not the envelope', () {
      expect(ApiErrorBody.tryParse(null), isNull);
      expect(ApiErrorBody.tryParse('oops'), isNull);
      expect(ApiErrorBody.tryParse({'data': {}}), isNull);
      expect(ApiErrorBody.tryParse({'error': 'oops'}), isNull);
      expect(
        ApiErrorBody.tryParse({
          'error': {'code': 1},
        }),
        isNull,
      );
      expect(
        ApiErrorBody.tryParse({
          'error': {'message': 'Only a message'},
        })?.message,
        'Only a message',
      );
    });
  });

  group('bad JSON', () {
    test('a JSON content type with a broken body', () async {
      expect(
        await mapped(_FakeAdapter(body: '{"data": ')),
        isA<BadResponseException>(),
      );
    });

    test('a 200 HTML page instead of JSON', () async {
      expect(
        await mapped(
          _FakeAdapter(
            body: '<html>Sign in to Wi-Fi</html>',
            contentType: 'text/html',
          ),
        ),
        isA<BadResponseException>(),
      );
    });

    test('an empty 200 body is not an error', () async {
      final dio = Dio()
        ..httpClientAdapter = _FakeAdapter(body: '', contentType: 'text/plain')
        ..interceptors.add(ErrorInterceptor());

      final response = await dio.get<Object?>('https://mock.test/v1/ping');

      expect(response.statusCode, 200);
    });
  });

  test('an already mapped error is passed through unchanged', () {
    const original = UnauthorizedException('after refresh');

    expect(
      ErrorInterceptor.mapDioException(
        ofType(DioExceptionType.unknown, error: original),
      ),
      same(original),
    );
  });

  group('every mapped exception becomes the right failure', () {
    final cases = <AppException, Failure>{
      const NoConnectionException(): const NoConnectionFailure(),
      const RequestTimeoutException(): const TimeoutFailure(),
      const UnauthorizedException(): const SessionExpiredFailure(),
      const ForbiddenException(): const ForbiddenFailure(),
      const NotFoundException(): const NotFoundFailure(),
      const ServerException(): const ServerFailure(),
      const BadResponseException(): const ServerFailure(),
    };
    cases.forEach((exception, failure) {
      test('${exception.runtimeType} -> ${failure.runtimeType}', () {
        expect(Failure.fromException(exception), failure);
      });
    });
  });
}
