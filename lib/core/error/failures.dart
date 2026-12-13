import 'package:equatable/equatable.dart';

import 'exceptions.dart';

/// A typed error that a repository returns instead of throwing.
///
/// [message] is short, plain and safe to show on screen.
sealed class Failure extends Equatable {
  const Failure(this.message, {this.canRetry = false});

  /// Text shown to the user.
  final String message;

  /// Whether a Retry button makes sense for this failure.
  final bool canRetry;

  /// Maps any caught error to a [Failure]. Unknown errors become
  /// [UnexpectedFailure], so raw exceptions never reach the UI.
  factory Failure.fromException(Object error) => switch (error) {
    NoConnectionException() => const NoConnectionFailure(),
    RequestTimeoutException() => const TimeoutFailure(),
    UnauthorizedException() => const SessionExpiredFailure(),
    ForbiddenException() => const ForbiddenFailure(),
    NotFoundException() => const NotFoundFailure(),
    ConflictException() => const ConflictFailure(),
    ServerException() => const ServerFailure(),
    BadResponseException() || FormatException() => const ServerFailure(),
    _ => const UnexpectedFailure(),
  };

  @override
  List<Object?> get props => [message, canRetry];
}

/// No connection.
final class NoConnectionFailure extends Failure {
  const NoConnectionFailure()
    : super(
        "You're offline. Check your connection and try again.",
        canRetry: true,
      );
}

/// The server took too long.
final class TimeoutFailure extends Failure {
  const TimeoutFailure()
    : super('The server is taking too long. Try again.', canRetry: true);
}

/// The session ended and could not be refreshed.
final class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure()
    : super('Your session has ended. Please log in again.');
}

/// HTTP 403.
final class ForbiddenFailure extends Failure {
  const ForbiddenFailure() : super("You don't have access to this.");
}

/// HTTP 404.
final class NotFoundFailure extends Failure {
  const NotFoundFailure() : super('This order could not be found.');
}

/// HTTP 409.
final class ConflictFailure extends Failure {
  const ConflictFailure() : super('This change is not allowed right now.');
}

/// HTTP 5xx or a response the app could not read.
final class ServerFailure extends Failure {
  const ServerFailure()
    : super(
        'Something went wrong on our side. Try again shortly.',
        canRetry: true,
      );
}

/// Wrong email or password. Deliberately generic.
final class InvalidCredentialsFailure extends Failure {
  const InvalidCredentialsFailure() : super('Invalid email or password.');
}

/// Firebase Auth throttled the sign-in attempts.
final class TooManyAttemptsFailure extends Failure {
  const TooManyAttemptsFailure()
    : super('Too many attempts. Wait a few minutes or reset your password.');
}

/// A saved session could not be checked: no connection and nothing cached.
/// The session is kept; the user can retry.
final class OfflineFailure extends Failure {
  const OfflineFailure()
    : super("You're offline. Check your connection.", canRetry: true);
}

/// Signed in with an account that is not a merchant, e.g. an admin.
final class NotMerchantFailure extends Failure {
  const NotMerchantFailure() : super('This app is for merchant accounts.');
}

/// The account has no usable `users/{uid}` profile or merchant claim.
final class AccountNotSetUpFailure extends Failure {
  const AccountNotSetUpFailure()
    : super('Your account is not set up yet. Contact support.');
}

/// The Excel file could not be built or saved on the phone.
final class ExportFailure extends Failure {
  const ExportFailure()
    : super("Couldn't create the Excel file.", canRetry: true);
}

/// No app on the phone can open the file.
final class NoAppToOpenFailure extends Failure {
  const NoAppToOpenFailure()
    : super('No app on this phone can open Excel files. Try Share instead.');
}

/// Anything not covered above.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure()
    : super('Something went wrong. Try again.', canRetry: true);
}
