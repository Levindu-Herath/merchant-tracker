import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:merchant_tracker/features/notifications/presentation/pages/notifications_page.dart';
import 'package:merchant_tracker/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:merchant_tracker/features/notifications/presentation/widgets/permission_banner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shimmer/shimmer.dart';

import '../../notification_fixtures.dart';

class _MockCubit extends MockCubit<NotificationsState>
    implements NotificationsCubit {}

void main() {
  late _MockCubit cubit;

  setUpAll(() => registerFallbackValue(testNotification()));

  setUp(() {
    cubit = _MockCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
    when(() => cubit.refreshPermission()).thenAnswer((_) async {});
    when(() => cubit.openSettings()).thenAnswer((_) async {});
    when(() => cubit.markRead(any())).thenAnswer((_) async => null);
    when(() => cubit.markAllRead()).thenAnswer((_) async => null);
  });

  Future<void> pump(WidgetTester tester, NotificationsState state) async {
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(
      cubit,
      const Stream<NotificationsState>.empty(),
      initialState: state,
    );
    final router = GoRouter(
      initialLocation: '/notifications',
      routes: [
        GoRoute(
          path: '/notifications',
          builder: (_, _) => BlocProvider<NotificationsCubit>.value(
            value: cubit,
            child: const NotificationsPage(),
          ),
        ),
        GoRoute(
          path: '/orders/:id',
          builder: (_, state) => Text('order ${state.pathParameters['id']}'),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pump();
  }

  testWidgets('loading shows the shimmer', (tester) async {
    await pump(tester, const NotificationsLoading());
    expect(find.byType(Shimmer), findsWidgets);
  });

  testWidgets('rows show title, status, time and an unread dot', (
    tester,
  ) async {
    await pump(
      tester,
      NotificationsLoaded([
        testNotification(),
        testNotification(id: 'n2', orderId: 'CF0003068', read: true),
      ]),
    );
    expect(find.text('Order CF0003034 updated'), findsOneWidget);
    expect(find.text('Out for Delivery'), findsNWidgets(2));
    // 04:30 UTC is 10:00 in Colombo.
    expect(find.text('14/12/2026 10:00'), findsNWidgets(2));
    expect(find.byKey(NotificationTile.unreadDotKey('n1')), findsOneWidget);
    expect(find.byKey(NotificationTile.unreadDotKey('n2')), findsNothing);
    expect(find.byType(PermissionBanner), findsNothing);
  });

  testWidgets('tapping a row marks it read and opens the order', (
    tester,
  ) async {
    await pump(tester, NotificationsLoaded([testNotification()]));
    await tester.tap(find.byKey(NotificationsPage.rowKey('n1')));
    await tester.pumpAndSettle();
    verify(() => cubit.markRead(testNotification())).called(1);
    expect(find.text('order CF0003034'), findsOneWidget);
  });

  testWidgets('Mark all as read is enabled only with unread rows', (
    tester,
  ) async {
    await pump(tester, NotificationsLoaded([testNotification()]));
    await tester.tap(find.byKey(NotificationsPage.markAllKey));
    await tester.pump();
    verify(() => cubit.markAllRead()).called(1);
  });

  testWidgets('Mark all as read is disabled when all are read', (tester) async {
    await pump(tester, NotificationsLoaded([testNotification(read: true)]));
    final button = tester.widget<TextButton>(
      find.byKey(NotificationsPage.markAllKey),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('empty says so', (tester) async {
    await pump(tester, const NotificationsEmpty());
    expect(
      find.text(
        "No notifications yet. You'll see status changes on your orders here.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('denied permission shows the banner with Open settings', (
    tester,
  ) async {
    await pump(tester, const NotificationsEmpty(permissionDenied: true));
    expect(
      find.text('Turn on notifications to hear about status changes.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(PermissionBanner.openSettingsKey));
    verify(() => cubit.openSettings()).called(1);
  });

  testWidgets('failure shows a plain message and Retry', (tester) async {
    await pump(tester, const NotificationsFailure(NoConnectionFailure()));
    expect(
      find.text("You're offline. Check your connection and try again."),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    verify(() => cubit.retry()).called(1);
  });
}
