import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/notifications/domain/push_registry.dart';
import 'package:merchant_tracker/features/notifications/presentation/cubit/push_setup_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../notification_fixtures.dart';

void main() {
  late MockPushRegistry registry;
  late MockPushPrimer primer;

  setUp(() {
    registry = MockPushRegistry();
    primer = MockPushPrimer();
    when(() => primer.wasShown()).thenAnswer((_) async => false);
    when(() => primer.markShown()).thenAnswer((_) async {});
    when(() => registry.requestPermission())
        .thenAnswer((_) async => PushPermission.granted);
    when(() => registry.register(any()))
        .thenAnswer((_) async => PushAvailability.available);
  });

  PushSetupCubit build() => PushSetupCubit(registry, primer);

  const done = PushSetupDone(
    testUid,
    permission: PushPermission.granted,
    availability: PushAvailability.available,
  );

  blocTest<PushSetupCubit, PushSetupState>(
    'first sign-in explains, then asks and registers',
    build: build,
    act: (cubit) async {
      await cubit.start(testUid);
      verifyNever(() => registry.requestPermission());
      await cubit.explained();
    },
    expect: () => [
      const PushSetupExplaining(testUid),
      const PushSetupWorking(testUid),
      done,
    ],
    verify: (_) {
      verifyInOrder([
        () => primer.markShown(),
        () => registry.requestPermission(),
        () => registry.register(testUid),
      ]);
    },
  );

  blocTest<PushSetupCubit, PushSetupState>(
    'later sign-ins skip the explanation',
    setUp: () => when(() => primer.wasShown()).thenAnswer((_) async => true),
    build: build,
    act: (cubit) => cubit.start(testUid),
    expect: () => [const PushSetupWorking(testUid), done],
    verify: (_) => verifyNever(() => primer.markShown()),
  );

  blocTest<PushSetupCubit, PushSetupState>(
    'denied permission and no token still finish, so the app carries on',
    setUp: () {
      when(() => primer.wasShown()).thenAnswer((_) async => true);
      when(() => registry.requestPermission())
          .thenAnswer((_) async => PushPermission.denied);
      when(() => registry.register(any()))
          .thenAnswer((_) async => PushAvailability.unavailable);
    },
    build: build,
    act: (cubit) => cubit.start(testUid),
    expect: () => [
      const PushSetupWorking(testUid),
      const PushSetupDone(
        testUid,
        permission: PushPermission.denied,
        availability: PushAvailability.unavailable,
      ),
    ],
  );

  blocTest<PushSetupCubit, PushSetupState>(
    'starting again for the same user does nothing',
    setUp: () => when(() => primer.wasShown()).thenAnswer((_) async => true),
    build: build,
    seed: () => done,
    act: (cubit) => cubit.start(testUid),
    expect: () => <PushSetupState>[],
  );

  blocTest<PushSetupCubit, PushSetupState>(
    'reset on sign-out lets the next sign-in set up again',
    setUp: () => when(() => primer.wasShown()).thenAnswer((_) async => true),
    build: build,
    seed: () => done,
    act: (cubit) async {
      cubit.reset();
      await cubit.start('uid-2');
    },
    expect: () => [
      const PushSetupIdle(),
      const PushSetupWorking('uid-2'),
      const PushSetupDone(
        'uid-2',
        permission: PushPermission.granted,
        availability: PushAvailability.available,
      ),
    ],
  );
}
