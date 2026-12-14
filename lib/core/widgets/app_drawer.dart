import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../network/mock_response.dart';

/// The navigation drawer behind the Figma hamburger menu.
///
/// In debug builds it also shows "Simulate response" when the app provides
/// a [MockResponseScope] with settings in it.
class AppDrawer extends StatelessWidget {
  /// Creates the drawer.
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final mockResponses = kDebugMode
        ? context.read<MockResponseScope>().settings
        : null;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: const BoxDecoration(gradient: AppGradients.primary),
              child: Text(
                'Merchant Tracker',
                style: AppTextStyles.title.copyWith(color: AppColors.onPrimary),
              ),
            ),
            _DrawerItem(
              icon: Icons.dashboard_outlined,
              label: 'Dashboard',
              path: AppRoutes.dashboard,
              location: location,
            ),
            _DrawerItem(
              icon: Icons.inventory_2_outlined,
              label: 'My Orders',
              path: AppRoutes.orders,
              location: location,
            ),
            _DrawerItem(
              icon: Icons.notifications_none,
              label: 'Notifications',
              path: AppRoutes.notifications,
              location: location,
            ),
            _DrawerItem(
              icon: Icons.file_download_outlined,
              label: 'Exports',
              path: AppRoutes.exports,
              location: location,
            ),
            const Spacer(),
            if (mockResponses != null) _SimulateResponseTile(mockResponses),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Log out'),
              onTap: () {
                Navigator.of(context).pop();
                context.read<AuthBloc>().add(const LogoutRequested());
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// One destination; highlighted while [location] is under [path].
class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.path,
    required this.location,
  });

  final IconData icon;
  final String label;
  final String path;
  final String location;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: location.startsWith(path),
      selectedColor: AppColors.primary,
      onTap: () {
        Navigator.of(context).pop();
        context.go(path);
      },
    );
  }
}

/// Debug-only drawer entry that makes the Postman mock return a 401, a 500
/// or the empty list. Never built in release: the caller checks [kDebugMode].
class _SimulateResponseTile extends StatelessWidget {
  const _SimulateResponseTile(this.settings);

  final MockResponseSettings settings;

  Future<void> _choose(BuildContext context) async {
    final picked = await showDialog<SimulatedResponse>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Simulate response'),
        children: [
          RadioGroup<SimulatedResponse>(
            groupValue: settings.value,
            onChanged: (value) => Navigator.of(context).pop(value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final option in SimulatedResponse.values)
                  RadioListTile<SimulatedResponse>(
                    key: ValueKey('simulate_${option.name}'),
                    value: option,
                    title: Text(option.label),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked != null) settings.value = picked;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SimulatedResponse>(
      valueListenable: settings,
      builder: (context, value, _) => ListTile(
        key: const ValueKey('drawer_simulate_response'),
        leading: const Icon(Icons.bug_report_outlined),
        title: const Text('Simulate response'),
        subtitle: const Text('Debug only'),
        trailing: Text(
          value.label,
          style: value == SimulatedResponse.none
              ? AppTextStyles.caption
              : AppTextStyles.caption.copyWith(color: AppColors.error),
        ),
        onTap: () => _choose(context),
      ),
    );
  }
}
