import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/notifications/presentation/cubit/unread_count_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../notification_fixtures.dart';

void main() {
  late MockNotificationRepository repo;
  late StreamController<int> counts;

  setUp(() {
    repo = MockNotificationRepository();
    counts = StreamController.broadcast();
    when(() => repo.watchUnreadCount(testUid)).thenAnswer((_) => counts.stream);
  });

  tearDown(() => counts.close());

  Future<void> tick() => Future<void>.delayed(Duration.zero);

  blocTest<UnreadCountCubit, int>(
    'follows the live unread count',
    build: () => UnreadCountCubit(repo),
    act: (cubit) async {
      await cubit.watch(testUid);
      await tick();
      counts
        ..add(2)
        ..add(3)
        ..add(0);
    },
    expect: () => [2, 3, 0],
  );

  blocTest<UnreadCountCubit, int>(
    'stop on sign-out clears the badge and stops listening',
    build: () => UnreadCountCubit(repo),
    act: (cubit) async {
      await cubit.watch(testUid);
      await tick();
      counts.add(4);
      await tick();
      await cubit.stop();
      counts.add(5);
    },
    expect: () => [4, 0],
  );

  blocTest<UnreadCountCubit, int>(
    'watching the same user twice keeps one subscription',
    build: () => UnreadCountCubit(repo),
    act: (cubit) async {
      await cubit.watch(testUid);
      await cubit.watch(testUid);
    },
    verify: (_) => verify(() => repo.watchUnreadCount(testUid)).called(1),
  );

  test('watch after close does not start a listener', () async {
    final cubit = UnreadCountCubit(repo);
    await cubit.close();

    await cubit.watch(testUid);

    verifyNever(() => repo.watchUnreadCount(any()));
    expect(counts.hasListener, isFalse);
  });
}
