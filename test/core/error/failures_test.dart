import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';

void main() {
  test('exceptions map to failures', () {
    expect(
      Failure.fromException(const NoConnectionException()),
      const NoConnectionFailure(),
    );
    expect(
      Failure.fromException(const UnauthorizedException()),
      const SessionExpiredFailure(),
    );
    expect(
      Failure.fromException(const FormatException()),
      const ServerFailure(),
    );
    expect(Failure.fromException(StateError('x')), const UnexpectedFailure());
  });

  test('Result.fold picks the right branch', () {
    const ok = Result<int>.ok(2);
    const err = Result<int>.err(NotFoundFailure());
    expect(ok.fold((v) => v * 2, (_) => -1), 4);
    expect(err.fold((v) => v, (f) => f.message), contains('could not'));
  });
}
