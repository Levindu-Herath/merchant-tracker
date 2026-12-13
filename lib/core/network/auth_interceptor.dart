import 'package:dio/dio.dart';

/// Returns the current Firebase ID token, or null when signed out.
/// Pass `forceRefresh: true` to get a fresh token from Firebase.
typedef IdTokenProvider = Future<String?> Function({bool forceRefresh});

/// Adds `Authorization: Bearer <Firebase ID token>` to every request.
///
/// Stub: the "on 401, refresh once and retry, then report session expired"
/// flow is added with `AuthBloc` in the auth feature.
class AuthInterceptor extends Interceptor {
  /// Creates the interceptor with a way to read the current ID token.
  AuthInterceptor(this._tokenProvider);

  final IdTokenProvider _tokenProvider;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenProvider();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}
