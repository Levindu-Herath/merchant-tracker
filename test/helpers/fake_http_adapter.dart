import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A canned HTTP reply for [FakeHttpAdapter].
typedef FakeReply = ({int status, String body, String contentType});

/// Answers each request from [routes] by path, and records the paths asked.
/// An unknown path gets a 404 with no body.
class FakeHttpAdapter implements HttpClientAdapter {
  /// Creates the adapter.
  FakeHttpAdapter(this.routes);

  /// Reply for each request path.
  final Map<String, FakeReply> routes;

  /// Paths requested, in order.
  final requested = <String>[];

  /// Full URIs requested, with query strings, in order.
  final requestedUris = <Uri>[];

  /// A JSON reply with [status].
  static FakeReply json(String body, {int status = 200}) =>
      (status: status, body: body, contentType: Headers.jsonContentType);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requested.add(options.uri.path);
    requestedUris.add(options.uri);
    final reply =
        routes[options.uri.path] ??
        (status: 404, body: '', contentType: 'text/plain');
    return ResponseBody.fromString(
      reply.body,
      reply.status,
      headers: {
        Headers.contentTypeHeader: [reply.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
