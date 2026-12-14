import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/colors.dart';
import '../cubit/unread_count_cubit.dart';

/// The app bar bell with a live unread count. Opens Notifications.
class UnreadBell extends StatelessWidget {
  /// Creates the bell.
  const UnreadBell({super.key});

  /// Key of the bell button, for tests.
  static const buttonKey = Key('unread_bell');

  /// The badge text: the count, or "99+".
  static String badgeLabel(int count) => count > 99 ? '99+' : '$count';

  @override
  Widget build(BuildContext context) {
    final count = _count(context);
    return IconButton(
      key: buttonKey,
      tooltip: count == 0
          ? 'Notifications'
          : 'Notifications, ${badgeLabel(count)} unread',
      onPressed: () => context.push(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.error,
        textColor: AppColors.onPrimary,
        label: Text(badgeLabel(count)),
        child: Icon(count > 0 ? Icons.notifications : Icons.notifications_none),
      ),
    );
  }

  /// The count from the app-wide cubit. Screens pumped alone in widget
  /// tests have no cubit above them; they show a plain bell.
  static int _count(BuildContext context) {
    try {
      return context.watch<UnreadCountCubit>().state;
    } on ProviderNotFoundException {
      return 0;
    }
  }
}
