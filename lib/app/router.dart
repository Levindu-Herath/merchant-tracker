import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'placeholder_page.dart';
import 'session_cubit.dart';

/// Every route path in the app.
abstract final class AppRoutes {
  /// Session restore.
  static const splash = '/splash';

  /// Sign in.
  static const login = '/login';

  /// Password reset request.
  static const forgotPassword = '/forgot-password';

  /// Home after sign-in.
  static const dashboard = '/dashboard';

  /// Status statistics under the dashboard.
  static const dashboardStatus = '/dashboard/status';

  /// My Orders grid.
  static const orders = '/orders';

  /// Notifications inbox.
  static const notifications = '/notifications';

  /// Past Excel exports.
  static const exports = '/exports';

  /// Order list filtered by a status code, or `all`.
  static String ordersByStatus(String status) => '/orders/status/$status';

  /// Order details.
  static String order(String id) => '/orders/$id';

  /// Order activity tabs: `history`, `invoices` or `remarks`.
  static String orderActivity(String id, {String tab = 'history'}) =>
      '/orders/$id/activity?tab=$tab';

  /// Order tracking map.
  static String orderTrack(String id) => '/orders/$id/track';

  /// Routes open without a session.
  static const publicRoutes = {login, forgotPassword};
}

/// Decides where [location] should go for a given session [status].
/// Returns null to stay. Pure, so it is unit tested without a router.
String? authRedirect(SessionStatus status, String location) {
  final isPublic = AppRoutes.publicRoutes.contains(location);
  final isSplash = location == AppRoutes.splash;
  return switch (status) {
    SessionStatus.unknown => isSplash ? null : AppRoutes.splash,
    SessionStatus.signedOut => isPublic ? null : AppRoutes.login,
    SessionStatus.signedIn => isPublic || isSplash ? AppRoutes.dashboard : null,
  };
}

/// Builds the app router. Redirects re-run whenever [session] emits.
GoRouter createRouter(SessionCubit session) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: StreamListenable(session.stream),
    redirect: (context, state) =>
        authRedirect(session.state, state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => PlaceholderPage(
          title: 'Login',
          route: state.uri.toString(),
          showAppBar: false,
          actions: [
            PlaceholderAction(
              'Sign in (placeholder)',
              () => context.read<SessionCubit>().signIn(),
            ),
            PlaceholderAction(
              'Forgot password',
              () => context.go(AppRoutes.forgotPassword),
            ),
          ],
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => PlaceholderPage(
          title: 'Forgot password',
          route: state.uri.toString(),
          actions: [
            PlaceholderAction(
              'Back to login',
              () => context.go(AppRoutes.login),
            ),
          ],
        ),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => PlaceholderPage(
          title: 'Dashboard',
          route: state.uri.toString(),
          showDrawer: true,
          actions: [
            PlaceholderAction(
              'Status statistics',
              () => context.push(AppRoutes.dashboardStatus),
            ),
          ],
        ),
        routes: [
          GoRoute(
            path: 'status',
            builder: (context, state) => PlaceholderPage(
              title: 'Status statistics',
              route: state.uri.toString(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.orders,
        builder: (context, state) => PlaceholderPage(
          title: 'My Orders',
          route: state.uri.toString(),
          showDrawer: true,
          actions: [
            PlaceholderAction(
              'All orders',
              () => context.push(AppRoutes.ordersByStatus('all')),
            ),
            PlaceholderAction(
              'Delivered orders',
              () => context.push(AppRoutes.ordersByStatus('delivered')),
            ),
          ],
        ),
        routes: [
          // Before ':id' so "status" is never read as an order ID.
          GoRoute(
            path: 'status/:status',
            builder: (context, state) => PlaceholderPage(
              title: 'Orders: ${state.pathParameters['status']}',
              route: state.uri.toString(),
              actions: [
                PlaceholderAction(
                  'Order CF0003034',
                  () => context.push(AppRoutes.order('CF0003034')),
                ),
              ],
            ),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return PlaceholderPage(
                title: 'Order $id',
                route: state.uri.toString(),
                actions: [
                  PlaceholderAction(
                    'Activity',
                    () => context.push(AppRoutes.orderActivity(id)),
                  ),
                  PlaceholderAction(
                    'Remarks',
                    () => context.push(
                      AppRoutes.orderActivity(id, tab: 'remarks'),
                    ),
                  ),
                  PlaceholderAction(
                    'Track',
                    () => context.push(AppRoutes.orderTrack(id)),
                  ),
                ],
              );
            },
            routes: [
              GoRoute(
                path: 'activity',
                builder: (context, state) => ActivityPlaceholderPage(
                  orderId: state.pathParameters['id']!,
                  initialTab: switch (state.uri.queryParameters['tab']) {
                    'invoices' => 1,
                    'remarks' => 2,
                    _ => 0,
                  },
                ),
              ),
              GoRoute(
                path: 'track',
                builder: (context, state) => PlaceholderPage(
                  title: 'Track ${state.pathParameters['id']}',
                  route: state.uri.toString(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => PlaceholderPage(
          title: 'Notifications',
          route: state.uri.toString(),
          showDrawer: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.exports,
        builder: (context, state) => PlaceholderPage(
          title: 'Exports',
          route: state.uri.toString(),
          showDrawer: true,
        ),
      ),
    ],
  );
}

/// Adapts a [Stream] to a [Listenable] for `GoRouter.refreshListenable`.
class StreamListenable extends ChangeNotifier {
  /// Notifies listeners on every event of [stream].
  StreamListenable(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
