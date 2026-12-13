import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/network/dio_client.dart';
import 'package:merchant_tracker/core/network/mock_response.dart';

/// Records the headers of every request and answers 200.
class _RecordingAdapter implements HttpClientAdapter {
  final headers = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    headers.add(Map.of(options.headers));
    return ResponseBody.fromString(
      '{"data":[]}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late MockResponseSettings settings;
  late _RecordingAdapter adapter;
  late Dio dio;

  setUp(() {
    settings = MockResponseSettings();
    adapter = _RecordingAdapter();
    // Tests run in debug mode, so createDio adds the interceptor.
    dio = createDio(
      baseUrl: 'https://mock.test',
      tokenProvider: ({bool forceRefresh = false}) async => 'token',
      onSessionExpired: () {},
      mockResponses: settings,
    )..httpClientAdapter = adapter;
  });

  tearDown(() => settings.dispose());

  Future<Map<String, dynamic>> sent(String path) async {
    await dio.get<Object?>(path);
    return adapter.headers.last;
  }

  test('starts with normal responses and adds no mock headers', () async {
    expect(settings.value, SimulatedResponse.none);

    final headers = await sent('/v1/dashboard/summary');

    expect(headers, isNot(contains(MockResponseInterceptor.codeHeader)));
    expect(headers, isNot(contains(MockResponseInterceptor.nameHeader)));
  });

  test('401 and 500 send x-mock-response-code', () async {
    settings.value = SimulatedResponse.unauthorized;
    expect(
      (await sent('/v1/dashboard/summary'))['x-mock-response-code'],
      '401',
    );

    settings.value = SimulatedResponse.serverError;
    expect((await sent('/v1/orders'))['x-mock-response-code'], '500');
  });

  test('Empty picks the empty example on the orders list only', () async {
    settings.value = SimulatedResponse.empty;

    expect(
      (await sent('/v1/orders'))['x-mock-response-name'],
      '200 - empty list',
    );
    expect(
      await sent('/v1/dashboard/summary'),
      isNot(contains(MockResponseInterceptor.nameHeader)),
    );
  });

  test('switching back to None stops the headers', () async {
    settings.value = SimulatedResponse.serverError;
    await sent('/v1/orders');
    settings.value = SimulatedResponse.none;

    expect(
      await sent('/v1/orders'),
      isNot(contains(MockResponseInterceptor.codeHeader)),
    );
  });

  test('without settings no interceptor is added', () {
    final plain = createDio(
      baseUrl: 'https://mock.test',
      tokenProvider: ({bool forceRefresh = false}) async => 'token',
      onSessionExpired: () {},
    );

    expect(plain.interceptors.whereType<MockResponseInterceptor>(), isEmpty);
  });
}
