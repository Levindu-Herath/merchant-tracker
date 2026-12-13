import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';

/// The navigation drawer behind the Figma hamburger menu.
class AppDrawer extends StatelessWidget {
  /// Creates the drawer.
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;

    Widget item(IconData icon, String label, String path) => ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: location.startsWith(path),
      selectedColor: AppColors.primary,
      onTap: () {
        Navigator.of(context).pop();
        context.go(path);
      },
    );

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
            item(Icons.dashboard_outlined, 'Dashboard', AppRoutes.dashboard),
            item(Icons.inventory_2_outlined, 'My Orders', AppRoutes.orders),
            item(
              Icons.notifications_none,
              'Notifications',
              AppRoutes.notifications,
            ),
            item(Icons.file_download_outlined, 'Exports', AppRoutes.exports),
            const Spacer(),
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
