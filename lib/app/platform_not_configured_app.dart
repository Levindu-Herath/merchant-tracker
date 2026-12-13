import 'package:flutter/material.dart';

import '../core/widgets/app_error_view.dart';
import 'theme/app_theme.dart';

/// Shown instead of the app when Firebase has no options for this platform,
/// such as iOS before `flutterfire configure` is run on a Mac.
class PlatformNotConfiguredApp extends StatelessWidget {
  /// Creates the fallback app.
  const PlatformNotConfiguredApp({super.key, required this.platformName});

  /// Name shown in the message, e.g. "iOS".
  final String platformName;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: AppErrorView(
          icon: Icons.phonelink_setup,
          message: '$platformName is not configured yet.',
        ),
      ),
    );
  }
}
