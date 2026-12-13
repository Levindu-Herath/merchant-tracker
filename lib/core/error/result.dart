import 'failures.dart';

/// The outcome of a repository call: [Ok] with a value or [Err] with a
/// [Failure]. Repositories return this and never throw.
sealed class Result<T> {
  const Result();

  /// A successful result.
  const factory Result.ok(T value) = Ok<T>;

  /// A failed result.
  const factory Result.err(Failure failure) = Err<T>;

  /// Runs [onOk] or [onErr] depending on the outcome.
  R fold<R>(R Function(T value) onOk, R Function(Failure failure) onErr) =>
      switch (this) {
        Ok<T>(:final value) => onOk(value),
        Err<T>(:final failure) => onErr(failure),
      };

  /// Whether this is an [Ok].
  bool get isOk => this is Ok<T>;
}

/// A successful [Result].
final class Ok<T> extends Result<T> {
  const Ok(this.value);

  /// The returned value.
  final T value;
}

/// A failed [Result].
final class Err<T> extends Result<T> {
  const Err(this.failure);

  /// Why the call failed.
  final Failure failure;
}
