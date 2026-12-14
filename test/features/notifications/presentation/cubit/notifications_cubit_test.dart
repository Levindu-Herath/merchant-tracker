import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/notifications/domain/app_notification.dart';
import 'package:merchant_tracker/features/notifications/domain/push_registry.dart';
import 'package:merchant_tracker/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../notification_fixtures.dart';

void main() {
  late MockNotificationRepository repo;
  late MockPushRegistry push;
  late MockSystemSettings settings;
  late StreamController<Result<List<AppNotification>>> inbox;

  final unread = testNotification();
  final read = testNotification(id: 'n2', orderId: 'CF0003068', read: true);

  setUp(() {
    repo = MockNotificationRepository();
    push = MockPushRegistry();
    settings = MockSystemSettings();
    inbox = StreamController.broadcast();
    when(() => repo.watchInbox(testUid)).thenAnswer((_) => inbox.stream);
    when(() => repo.markRead(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => repo.markAllRead(any())).thenAnswer((_) async => const Ok(null));
    when(() => push.permission())
        .thenAnswer((_) async => PushPermission.granted);
    when(() => settings.openNotificationSettings()).thenAnswer((_) async {});
  });

  tearDown(() => inbox.close());

  NotificationsCubit build() => NotificationsCubit(repo, push, settings);

  /// Lets the cubit subscribe before an event is added.
  Future<void> tick() => Future<void>.delayed(Duration.zero);

  group('stream', () {
    blocTest<NotificationsCubit, NotificationsState>(
      'loads, then follows live changes',
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(Ok([unread]));
        await tick();
        // The status function adds one; the merchant reads the other.
        inbox.add(Ok([read, testNotification(read: true)]));
      },
      expect: () => [
        const NotificationsLoading(),
        NotificationsLoaded([unread]),
        NotificationsLoaded([read, testNotification(read: true)]),
      ],
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'no notifications is empty',
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(const Ok([]));
      },
      expect: () => [const NotificationsLoading(), const NotificationsEmpty()],
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'a stream error is a failure, and retry listens again',
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(const Err(NoConnectionFailure()));
        await tick();
        await cubit.retry();
        await tick();
        inbox.add(Ok([unread]));
      },
      expect: () => [
        const NotificationsLoading(),
        const NotificationsFailure(NoConnectionFailure()),
        const NotificationsLoading(),
        NotificationsLoaded([unread]),
      ],
      verify: (_) => verify(() => repo.watchInbox(testUid)).called(2),
    );
  });

  group('permission banner', () {
    blocTest<NotificationsCubit, NotificationsState>(
      'shows when notifications are turned off',
      setUp: () =>
          when(() => push.permission())
              .thenAnswer((_) async => PushPermission.denied),
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(const Ok([]));
      },
      expect: () => [
        const NotificationsLoading(),
        const NotificationsEmpty(permissionDenied: true),
      ],
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'hides after they are turned on in settings',
      setUp: () =>
          when(() => push.permission())
              .thenAnswer((_) async => PushPermission.denied),
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(Ok([unread]));
        await tick();
        await cubit.openSettings();
        when(() => push.permission())
            .thenAnswer((_) async => PushPermission.granted);
        await cubit.refreshPermission();
      },
      expect: () => [
        const NotificationsLoading(),
        NotificationsLoaded([unread], permissionDenied: true),
        NotificationsLoaded([unread]),
      ],
      verify: (_) =>
          verify(() => settings.openNotificationSettings()).called(1),
    );
  });

  group('mark read', () {
    blocTest<NotificationsCubit, NotificationsState>(
      'updates the unread notification',
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        expect(await cubit.markRead(unread), isNull);
      },
      verify: (_) => verify(() => repo.markRead(testUid, 'n1')).called(1),
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'skips one that is already read',
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await cubit.markRead(read);
      },
      verify: (_) => verifyNever(() => repo.markRead(any(), any())),
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'returns the failure for a snackbar',
      setUp: () =>
          when(() => repo.markRead(any(), any()))
              .thenAnswer((_) async => const Err(ForbiddenFailure())),
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        expect(await cubit.markRead(unread), const ForbiddenFailure());
      },
    );
  });

  group('mark all read', () {
    blocTest<NotificationsCubit, NotificationsState>(
      'shows progress, then the live list clears the dots',
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(Ok([unread, read]));
        await tick();
        expect(await cubit.markAllRead(), isNull);
        inbox.add(Ok([testNotification(read: true), read]));
      },
      expect: () => [
        const NotificationsLoading(),
        NotificationsLoaded([unread, read]),
        NotificationsLoaded([unread, read], markingAll: true),
        NotificationsLoaded([unread, read]),
        NotificationsLoaded([testNotification(read: true), read]),
      ],
      verify: (_) => verify(() => repo.markAllRead(testUid)).called(1),
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'does nothing when everything is read',
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(Ok([read]));
        await tick();
        await cubit.markAllRead();
      },
      expect: () => [
        const NotificationsLoading(),
        NotificationsLoaded([read]),
      ],
      verify: (_) => verifyNever(() => repo.markAllRead(any())),
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'a second tap while running is ignored',
      setUp: () {
        final pending = Completer<Result<void>>();
        when(() => repo.markAllRead(any())).thenAnswer((_) => pending.future);
        addTearDown(() => pending.complete(const Ok(null)));
      },
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(Ok([unread]));
        await tick();
        unawaited(cubit.markAllRead());
        unawaited(cubit.markAllRead());
      },
      verify: (_) => verify(() => repo.markAllRead(testUid)).called(1),
    );

    blocTest<NotificationsCubit, NotificationsState>(
      'a failure is returned and the button comes back',
      setUp: () =>
          when(() => repo.markAllRead(any()))
              .thenAnswer((_) async => const Err(NoConnectionFailure())),
      build: build,
      act: (cubit) async {
        await cubit.watch(testUid);
        await tick();
        inbox.add(Ok([unread]));
        await tick();
        expect(await cubit.markAllRead(), const NoConnectionFailure());
      },
      expect: () => [
        const NotificationsLoading(),
        NotificationsLoaded([unread]),
        NotificationsLoaded([unread], markingAll: true),
        NotificationsLoaded([unread]),
      ],
    );
  });
}
