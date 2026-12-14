import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/di/injection.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/cubit/forgot_password_cubit.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../features/dashboard/presentation/cubit/status_stats_cubit.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/dashboard/presentation/pages/status_stats_page.dart';
import '../features/notifications/presentation/cubit/notifications_cubit.dart';
import '../features/notifications/presentation/pages/notifications_page.dart';
import '../features/orders/domain/order_status.dart';
import '../features/orders/presentation/bloc/order_list_bloc.dart';
import '../features/orders/presentation/cubit/export_cubit.dart';
import '../features/orders/presentation/cubit/exports_cubit.dart';
import '../features/orders/presentation/cubit/invoice_history_cubit.dart';
import '../features/orders/presentation/cubit/order_details_cubit.dart';
import '../features/orders/presentation/cubit/order_history_cubit.dart';
import '../features/orders/presentation/cubit/order_summary_cubit.dart';
import '../features/orders/presentation/pages/exports_page.dart';
import '../features/orders/presentation/pages/my_orders_page.dart';
import '../features/orders/presentation/pages/order_activity_page.dart';
import '../features/orders/presentation/pages/order_details_page.dart';
import '../features/orders/presentation/pages/order_list_page.dart';
import '../features/orders/presentation/widgets/order_sheet.dart';
import '../features/remarks/domain/remark.dart';
import '../features/remarks/presentation/cubit/remarks_cubit.dart';
import '../features/tracking/presentation/cubit/tracking_cubit.dart';
import '../features/tracking/presentation/pages/tracking_page.dart';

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

/// Decides where [location] should go for the session [state].
/// Returns null to stay. Pure, so it is unit tested without a router.
///
/// - Unknown session or offline restore: stay on `/splash`.
/// - Signed out, or a login running: `/login` or `/forgot-password` only.
/// - Signed in: anything except splash, login and forgot password.
String? authRedirect(AuthState state, String location) {
  final isPublic = AppRoutes.publicRoutes.contains(location);
  final isSplash = location == AppRoutes.splash;
  return switch (state) {
    AuthUnknown() || AuthOffline() => isSplash ? null : AppRoutes.splash,
    Unauthenticated() || AuthInProgress() => isPublic ? null : AppRoutes.login,
    Authenticated() => isPublic || isSplash ? AppRoutes.dashboard : null,
  };
}

/// Builds the app router. Redirects re-run whenever [authBloc] emits.
GoRouter createRouter(AuthBloc authBloc) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: StreamListenable(authBloc.stream),
    redirect: (context, state) =>
        authRedirect(authBloc.state, state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<ForgotPasswordCubit>(),
          child: const ForgotPasswordPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<DashboardCubit>()..load(),
          child: const DashboardPage(),
        ),
        routes: [
          GoRoute(
            path: 'status',
            builder: (context, state) => BlocProvider(
              create: (_) {
                final cubit = getIt<StatusStatsCubit>();
                // Counts come from the live statuses, as on My Orders.
                if (authBloc.state case Authenticated(:final user)) {
                  cubit.load(merchantId: user.merchantId);
                } else {
                  cubit.load();
                }
                return cubit;
              },
              child: const StatusStatsPage(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.orders,
        builder: (context, state) => BlocProvider(
          create: (_) {
            final cubit = getIt<OrderSummaryCubit>();
            // The redirect only lets signed-in users here.
            if (authBloc.state case Authenticated(:final user)) {
              cubit.watch(user.merchantId);
            }
            return cubit;
          },
          child: const MyOrdersPage(),
        ),
        routes: [
          // Before ':id' so "status" is never read as an order ID.
          GoRoute(
            path: 'status/:status',
            builder: (context, state) {
              final status = OrderStatus.fromCode(
                state.pathParameters['status'],
              );
              final user = switch (authBloc.state) {
                Authenticated(:final user) => user,
                _ => null,
              };
              return MultiBlocProvider(
                providers: [
                  BlocProvider(
                    create: (_) => getIt<OrderListBloc>()
                      ..add(
                        OrderListStarted(
                          // 'all' and unknown codes show every order.
                          status: status == OrderStatus.unknown ? null : status,
                          merchantId: user?.merchantId,
                        ),
                      ),
                  ),
                  BlocProvider(
                    create: (_) => getIt<ExportCubit>(param1: user?.uid),
                  ),
                ],
                child: const OrderListPage(),
              );
            },
          ),
          // A child of /orders, so opening it directly (from a
          // notification) still has My Orders underneath the sheet.
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              return OrderDetailsPage.sheetPage(
                key: state.pageKey,
                child: BlocProvider(
                  create: (_) => getIt<OrderDetailsCubit>()
                    ..load(
                      id,
                      merchantId: switch (authBloc.state) {
                        Authenticated(:final user) => user.merchantId,
                        _ => null,
                      },
                    ),
                  child: OrderDetailsPage(orderId: id),
                ),
              );
            },
            routes: [
              GoRoute(
                path: 'activity',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['id']!;
                  final author = switch (authBloc.state) {
                    Authenticated(:final user) => RemarkAuthor(
                      uid: user.uid,
                      name: user.name,
                    ),
                    _ => null,
                  };
                  return OrderSheet.page(
                    key: state.pageKey,
                    barrierLabel: 'Close order activity',
                    child: MultiBlocProvider(
                      providers: [
                        BlocProvider(
                          create: (_) => getIt<OrderHistoryCubit>()..load(id),
                        ),
                        BlocProvider(
                          create: (_) => getIt<InvoiceHistoryCubit>()..load(id),
                        ),
                        BlocProvider(
                          create: (_) =>
                              getIt<RemarksCubit>()..watch(id, author: author),
                        ),
                      ],
                      child: OrderActivityPage(
                        orderId: id,
                        initialTab: ActivityTab.fromQuery(
                          state.uri.queryParameters['tab'],
                        ),
                      ),
                    ),
                  );
                },
              ),
              GoRoute(
                path: 'track',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return BlocProvider(
                    create: (_) => getIt<TrackingCubit>()
                      ..load(
                        id,
                        merchantId: switch (authBloc.state) {
                          Authenticated(:final user) => user.merchantId,
                          _ => null,
                        },
                      ),
                    child: TrackingPage(orderId: id),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => BlocProvider(
          create: (_) {
            final cubit = getIt<NotificationsCubit>();
            // The redirect only lets signed-in users here.
            if (authBloc.state case Authenticated(:final user)) {
              cubit.watch(user.uid);
            }
            return cubit;
          },
          child: const NotificationsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.exports,
        builder: (context, state) => BlocProvider(
          create: (_) {
            final cubit = getIt<ExportsCubit>();
            // The redirect only lets signed-in users here.
            if (authBloc.state case Authenticated(:final user)) {
              cubit.watch(user.uid);
            }
            return cubit;
          },
          child: const ExportsPage(),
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
