import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../domain/app_notification.dart';
import '../cubit/notifications_cubit.dart';
import '../widgets/notification_tile.dart';
import '../widgets/permission_banner.dart';

/// The inbox: status changes on the merchant's orders, newest first.
class NotificationsPage extends StatefulWidget {
  /// Creates the page. Expects a [NotificationsCubit] above it, watching.
  const NotificationsPage({super.key});

  /// Key of the row for notification [id], for tests.
  static Key rowKey(String id) => Key('notification_$id');

  /// Key of the "Mark all as read" button, for tests.
  static const markAllKey = Key('notifications_mark_all');

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Coming back from the system settings may have turned them on.
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<NotificationsCubit>().refreshPermission(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _open(AppNotification notification) async {
    final messenger = ScaffoldMessenger.of(context);
    final markRead = context.read<NotificationsCubit>().markRead(notification);
    context.push(AppRoutes.order(notification.orderId));
    final failure = await markRead;
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _markAll() async {
    final messenger = ScaffoldMessenger.of(context);
    final failure = await context.read<NotificationsCubit>().markAllRead();
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NotificationsCubit>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const MainAppBar(
        title: 'Notifications',
        titleStyle: AppTextStyles.pageTitleMedium,
      ),
      drawer: const AppDrawer(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, state) {
              final denied = switch (state) {
                NotificationsLoaded(:final permissionDenied) ||
                NotificationsEmpty(:final permissionDenied) => permissionDenied,
                _ => false,
              };
              final body = switch (state) {
                NotificationsInitial() ||
                NotificationsLoading() => const _Skeleton(),
                NotificationsLoaded() => _List(
                  state: state,
                  onOpen: _open,
                  onMarkAll: _markAll,
                ),
                NotificationsEmpty() => const EmptyView(
                  message:
                      "No notifications yet. You'll see status changes on "
                      'your orders here.',
                  icon: Icons.notifications_none,
                ),
                NotificationsFailure(:final failure) => AppErrorView(
                  message: failure.message,
                  icon: failure is NoConnectionFailure
                      ? Icons.wifi_off
                      : Icons.error_outline,
                  onRetry: cubit.retry,
                ),
              };
              return Column(
                children: [
                  if (denied)
                    PermissionBanner(onOpenSettings: cubit.openSettings),
                  Expanded(child: body),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.state,
    required this.onOpen,
    required this.onMarkAll,
  });

  final NotificationsLoaded state;
  final ValueChanged<AppNotification> onOpen;
  final VoidCallback onMarkAll;

  @override
  Widget build(BuildContext context) {
    final items = state.items;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.orderListInset,
        AppSpacing.sm,
        AppSizes.orderListInset,
        AppSizes.orderListInset,
      ),
      itemCount: items.length + 1,
      separatorBuilder: (_, index) =>
          SizedBox(height: index == 0 ? AppSpacing.xs : AppSizes.orderRowGap),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Align(
            alignment: Alignment.centerRight,
            child: state.markingAll
                ? const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: SizedBox.square(
                      dimension: AppSizes.buttonSpinner,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : TextButton(
                    key: NotificationsPage.markAllKey,
                    onPressed: state.hasUnread ? onMarkAll : null,
                    child: const Text('Mark all as read'),
                  ),
          );
        }
        final item = items[index - 1];
        return NotificationTile(
          key: NotificationsPage.rowKey(item.id),
          notification: item,
          onTap: () => onOpen(item),
        );
      },
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.orderListInset),
        itemCount: 5,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSizes.orderRowGap),
        itemBuilder: (_, _) => Container(
          height: AppSizes.orderRowHeight + AppSpacing.lg,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.panel),
            boxShadow: AppShadows.card,
          ),
          child: const AppShimmer(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 190, height: 14),
                SizedBox(height: AppSpacing.sm),
                ShimmerBox(width: 140, height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
