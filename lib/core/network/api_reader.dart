import 'package:dio/dio.dart';
import 'package:json_annotation/json_annotation.dart';

import '../error/exceptions.dart';

/// Reads the REST mock's response envelope `{ "data": ..., "meta": ... }`
/// and turns every problem into an [AppException].
///
/// Data sources call [get] for the body and [parse] around their DTO
/// mapping, so they only ever throw app exceptions.
class ApiReader {
  /// Reads through [_dio].
  const ApiReader(this._dio);

  final Dio _dio;

  /// GETs [path] and returns the whole envelope. Throws the mapped
  /// [AppException] for network and HTTP errors, and
  /// [BadResponseException] when the body is not an envelope.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, Object?>? query,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(path, queryParameters: query);
    } on DioException catch (e) {
      throw e.error is AppException
          ? e.error! as AppException
          : BadResponseException('GET $path (${e.type.name})');
    }
    final body = response.data;
    if (body is! Map<String, dynamic> || !body.containsKey('data')) {
      throw BadResponseException('GET $path: no data envelope');
    }
    return body;
  }

  /// Runs [read] and turns any shape error into [BadResponseException].
  static T parse<T>(String path, T Function() read) {
    try {
      return read();
    } on CheckedFromJsonException catch (e) {
      throw BadResponseException('GET $path: ${e.key} ${e.message}');
    } on FormatException catch (e) {
      throw BadResponseException('GET $path: ${e.message}');
    } on TypeError catch (e) {
      throw BadResponseException('GET $path: $e');
    }
  }

  /// [value] as a JSON object, or a [FormatException].
  static Map<String, dynamic> object(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw FormatException('Expected an object, got ${value.runtimeType}');
  }

  /// [value] as a list of JSON objects, or a [FormatException].
  static List<Map<String, dynamic>> objects(Object? value) {
    if (value is! List) {
      throw FormatException('Expected a list, got ${value.runtimeType}');
    }
    return [for (final item in value) object(item)];
  }
}
