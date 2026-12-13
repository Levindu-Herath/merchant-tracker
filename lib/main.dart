import 'dart:async';

import 'bootstrap.dart';
import 'core/utils/logger.dart';

/// Entry point. Run with `--dart-define-from-file=env/dev.json`.
void main() {
  runZonedGuarded(bootstrap, (error, stack) {
    AppLogger.error('Uncaught error', error: error, stackTrace: stack);
  });
}
