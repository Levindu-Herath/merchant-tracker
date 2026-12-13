import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';

/// The white top bar from the Dashboard frames: hamburger on the left, an
/// optional centred [title], and the bell that opens Notifications.
///
/// The page's Scaffold must have a drawer for the hamburger to work.
class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates the bar.
  const MainAppBar({
    super.key,
    this.title,
    this.titleStyle = AppTextStyles.pageTitle,
  });

  /// Centred title, such as "Dashboard". Status Statistics has none.
  final String? title;

  /// Style of [title]; My Orders uses a lighter one than Dashboard.
  final TextStyle titleStyle;

  /// Figma navigation bar: 108 high including the 44 status bar.
  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: height,
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Open navigation menu',
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: title == null ? null : Text(title!, style: titleStyle),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_none),
          tooltip: 'Notifications',
          onPressed: () => context.push(AppRoutes.notifications),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

/// "Powered by curfox.lk" under the Dashboard screens (Figma's "Powerd"
/// typo fixed).
class PoweredByFooter extends StatelessWidget {
  /// Creates the footer.
  const PoweredByFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Text(
        'Powered by curfox.lk',
        style: AppTextStyles.footer,
        textAlign: TextAlign.center,
      ),
    );
  }
}
