import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../utils/logger.dart';
import 'auth_interceptor.dart';
import 'error_interceptor.dart';

/// Builds the app's single [Dio] instance for the REST mock.
///
/// Order matters: auth adds the token and handles 401 first, the debug
/// logger sees the final request, and the error interceptor maps failures
/// last. [onSessionExpired] runs when a 401 survives a token refresh.
Dio createDio({
  required String baseUrl,
  required IdTokenProvider tokenProvider,
  required void Function() onSessionExpired,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      responseType: ResponseType.json,
      headers: {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    AuthInterceptor(
      tokenProvider: tokenProvider,
      dio: dio,
      onSessionExpired: onSessionExpired,
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        requestHeader: false,
        responseBody: false,
        logPrint: (line) => AppLogger.debug('$line', name: 'http'),
      ),
    );
  }
  dio.interceptors.add(ErrorInterceptor());
  return dio;
}
