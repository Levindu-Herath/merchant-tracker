/// Exceptions raised inside the data layer.
///
/// They never reach widgets: repositories catch them and return a `Failure`.
sealed class AppException implements Exception {
  const AppException([this.debugMessage, this.code]);

  /// Detail for logs only. Never shown to the user.
  final String? debugMessage;

  /// Machine code from the API error envelope, such as `ORDER_NOT_FOUND`,
  /// when the server sent one.
  final String? code;

  @override
  String toString() =>
      '$runtimeType(${[if (code != null) code, ?debugMessage].join(': ')})';
}

/// The device has no connection, or the host could not be reached.
final class NoConnectionException extends AppException {
  const NoConnectionException([super.debugMessage, super.code]);
}

/// The request timed out while connecting, sending or receiving.
final class RequestTimeoutException extends AppException {
  const RequestTimeoutException([super.debugMessage, super.code]);
}

/// HTTP 401 that a token refresh could not fix.
final class UnauthorizedException extends AppException {
  const UnauthorizedException([super.debugMessage, super.code]);
}

/// HTTP 403.
final class ForbiddenException extends AppException {
  const ForbiddenException([super.debugMessage, super.code]);
}

/// HTTP 404.
final class NotFoundException extends AppException {
  const NotFoundException([super.debugMessage, super.code]);
}

/// HTTP 409, for example a status change the rules do not allow.
final class ConflictException extends AppException {
  const ConflictException([super.debugMessage, super.code]);
}

/// HTTP 5xx.
final class ServerException extends AppException {
  const ServerException([super.debugMessage, super.code]);
}

/// The response body was not what the app expected.
final class BadResponseException extends AppException {
  const BadResponseException([super.debugMessage, super.code]);
}
