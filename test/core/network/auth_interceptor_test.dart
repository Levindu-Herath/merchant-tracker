import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/network/dio_client.dart';

/// Answers each request with the next status code and records the requests.
class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this._statuses);

  final List<int> _statuses;
  final requests = <RequestOptions>[];

  /// Authorization header of each request, captured when it was sent.
  final authHeaders = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    authHeaders.add(options.headers['Authorization']);
    return ResponseBody.fromString(
      '{"data":{}}',
      _statuses.removeAt(0),
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late List<bool> tokenCalls;
  late int expiredCalls;

  Dio build(List<int> statuses, {String? refreshedToken = 'fresh'}) {
    tokenCalls = [];
    expiredCalls = 0;
    final dio = createDio(
      baseUrl: 'https://mock.test',
      tokenProvider: ({bool forceRefresh = false}) async {
        tokenCalls.add(forceRefresh);
        return forceRefresh ? refreshedToken : 'cached';
      },
      onSessionExpired: () => expiredCalls++,
    );
    dio.httpClientAdapter = _QueueAdapter(statuses);
    return dio;
  }

  List<RequestOptions> requestsOf(Dio dio) =>
      (dio.httpClientAdapter as _QueueAdapter).requests;

  test('adds the cached token as a Bearer header', () async {
    final dio = build([200]);

    await dio.get<dynamic>('/v1/dashboard/summary');

    expect(requestsOf(dio).single.headers['Authorization'], 'Bearer cached');
    expect(tokenCalls, [false]);
  });

  test('a 401 refreshes the token once and retries once', () async {
    final dio = build([401, 200]);

    final response = await dio.get<dynamic>('/v1/dashboard/summary');

    expect(response.statusCode, 200);
    final adapter = dio.httpClientAdapter as _QueueAdapter;
    expect(adapter.authHeaders, ['Bearer cached', 'Bearer fresh']);
    expect(tokenCalls, [false, true]);
    expect(expiredCalls, 0);
  });

  test('a second 401 reports the session expired and stops', () async {
    final dio = build([401, 401]);

    await expectLater(
      dio.get<dynamic>('/v1/dashboard/summary'),
      throwsA(
        isA<DioException>().having(
          (e) => e.error,
          'error',
          isA<UnauthorizedException>(),
        ),
      ),
    );
    expect(requestsOf(dio), hasLength(2));
    expect(tokenCalls.where((forced) => forced), hasLength(1));
    expect(expiredCalls, 1);
  });

  test('no fresh token reports the session expired without retry', () async {
    final dio = build([401], refreshedToken: null);

    await expectLater(
      dio.get<dynamic>('/v1/dashboard/summary'),
      throwsA(isA<DioException>()),
    );
    expect(requestsOf(dio), hasLength(1));
    expect(expiredCalls, 1);
  });

  test('other errors pass through untouched', () async {
    final dio = build([500]);

    await expectLater(
      dio.get<dynamic>('/v1/dashboard/summary'),
      throwsA(
        isA<DioException>().having(
          (e) => e.error,
          'error',
          isA<ServerException>(),
        ),
      ),
    );
    expect(requestsOf(dio), hasLength(1));
    expect(tokenCalls, [false]);
  });
}
