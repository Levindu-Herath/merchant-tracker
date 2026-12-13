import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/platform_not_configured_app.dart';
import 'core/di/injection.dart';
import 'core/services/notification_service.dart';
import 'core/utils/logger.dart';
import 'firebase_options.dart';

/// Starts the app: error hooks, Firebase, dependencies, then [App].
///
/// If Firebase has no options for this platform (iOS until it is configured
/// on a Mac), shows a clear message instead of crashing.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    AppLogger.error(
      'Flutter error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error('Platform error', error: error, stackTrace: stack);
    return true;
  };

  final FirebaseOptions options;
  try {
    options = DefaultFirebaseOptions.currentPlatform;
  } on UnsupportedError catch (e) {
    AppLogger.error('Firebase not configured', error: e);
    runApp(PlatformNotConfiguredApp(platformName: _platformName()));
    return;
  }

  await Firebase.initializeApp(options: options);
  configureDependencies();
  await getIt<NotificationService>().init();

  runApp(const App());
}

String _platformName() => switch (defaultTargetPlatform) {
  TargetPlatform.iOS => 'iOS',
  TargetPlatform.android => 'Android',
  _ => 'This platform',
};
