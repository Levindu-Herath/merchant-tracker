import 'package:flutter/material.dart';

import '../core/widgets/app_drawer.dart';
import 'theme/app_theme.dart';
import 'theme/text_styles.dart';

/// A button on a [PlaceholderPage] that leads somewhere.
class PlaceholderAction {
  /// Creates an action with a label and what it does.
  const PlaceholderAction(this.label, this.onPressed);

  /// Button text.
  final String label;

  /// Called on tap.
  final VoidCallback onPressed;
}

/// Stand-in for a screen that is not built yet. Shows the route and buttons
/// to reach the routes below it, so the navigation can be tried end to end.
class PlaceholderPage extends StatelessWidget {
  /// Creates a placeholder.
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.route,
    this.actions = const [],
    this.showDrawer = false,
    this.showAppBar = true,
  });

  /// Screen name.
  final String title;

  /// The path that opened this page, shown for orientation.
  final String route;

  /// Buttons to other routes.
  final List<PlaceholderAction> actions;

  /// Whether this is a top-level screen with the navigation drawer.
  final bool showDrawer;

  /// Hide for full-bleed screens such as splash and login.
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showAppBar ? AppBar(title: Text(title)) : null,
      drawer: showDrawer ? const AppDrawer() : null,
      body: SafeArea(
        child: _PlaceholderBody(title: title, route: route, actions: actions),
      ),
    );
  }
}

class _PlaceholderBody extends StatelessWidget {
  const _PlaceholderBody({
    required this.title,
    required this.route,
    required this.actions,
  });

  final String title;
  final String route;
  final List<PlaceholderAction> actions;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        Text(title, style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.xs),
        Text(route, style: AppTextStyles.caption),
        const SizedBox(height: AppSpacing.xl),
        for (final action in actions) ...[
          OutlinedButton(
            onPressed: action.onPressed,
            child: Text(action.label),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
