/// Exceptions raised inside the data layer.
///
/// They never reach widgets: repositories catch them and return a `Failure`.
sealed class AppException implements Exception {
  const AppException([this.debugMessage]);

  /// Detail for logs only. Never shown to the user.
  final String? debugMessage;

  @override
  String toString() => '$runtimeType(${debugMessage ?? ''})';
}

/// The device has no connection, or the host could not be reached.
final class NoConnectionException extends AppException {
  const NoConnectionException([super.debugMessage]);
}

/// The request timed out while connecting, sending or receiving.
final class RequestTimeoutException extends AppException {
  const RequestTimeoutException([super.debugMessage]);
}

/// HTTP 401 that a token refresh could not fix.
final class UnauthorizedException extends AppException {
  const UnauthorizedException([super.debugMessage]);
}

/// HTTP 403.
final class ForbiddenException extends AppException {
  const ForbiddenException([super.debugMessage]);
}

/// HTTP 404.
final class NotFoundException extends AppException {
  const NotFoundException([super.debugMessage]);
}

/// HTTP 409, for example a status change the rules do not allow.
final class ConflictException extends AppException {
  const ConflictException([super.debugMessage]);
}

/// HTTP 5xx.
final class ServerException extends AppException {
  const ServerException([super.debugMessage]);
}

/// The response body was not what the app expected.
final class BadResponseException extends AppException {
  const BadResponseException([super.debugMessage]);
}
