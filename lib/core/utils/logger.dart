import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// App logger. Writes to the debug console in debug and profile builds and
/// does nothing in release, so no data leaks into device logs.
abstract final class AppLogger {
  /// Logs a debug message.
  static void debug(String message, {String name = 'app'}) {
    if (kReleaseMode) return;
    developer.log(message, name: name);
  }

  /// Logs an error with its stack trace.
  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String name = 'app',
  }) {
    if (kReleaseMode) return;
    developer.log(
      message,
      name: name,
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }
}
