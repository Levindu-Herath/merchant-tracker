import 'package:dio/dio.dart';

/// Returns the current Firebase ID token, or null when signed out or when it
/// cannot be fetched. Pass `forceRefresh: true` for a fresh token.
typedef IdTokenProvider = Future<String?> Function({bool forceRefresh});

/// Adds `Authorization: Bearer <Firebase ID token>` to every request.
///
/// On a 401 it forces one token refresh and retries the request once. If
/// the retry also gets 401, or no fresh token is available, it calls
/// [onSessionExpired] and passes the error on.
class AuthInterceptor extends Interceptor {
  /// Creates the interceptor. [dio] is the client used for the retry.
  AuthInterceptor({
    required this._tokenProvider,
    required this._dio,
    required this._onSessionExpired,
  });

  final IdTokenProvider _tokenProvider;
  final Dio _dio;
  final void Function() _onSessionExpired;

  /// Marks a request that is already the retry.
  static const retriedKey = 'auth_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // A retry already carries the freshly refreshed token.
    if (options.extra[retriedKey] != true) {
      final token = await _tokenProvider();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) return handler.next(err);

    final options = err.requestOptions;
    if (options.extra[retriedKey] == true) {
      // Second 401 for this request: the session is over.
      _onSessionExpired();
      return handler.next(err);
    }

    final token = await _tokenProvider(forceRefresh: true);
    if (token == null) {
      _onSessionExpired();
      return handler.next(err);
    }

    final retry = options.copyWith(
      headers: {...options.headers, 'Authorization': 'Bearer $token'},
      extra: {...options.extra, retriedKey: true},
    );
    try {
      handler.resolve(await _dio.fetch<dynamic>(retry));
    } on DioException catch (retryError) {
      // Already reported by this interceptor during the retry.
      handler.next(retryError);
    }
  }
}
