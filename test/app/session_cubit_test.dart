import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/session_cubit.dart';

void main() {
  group('SessionCubit', () {
    test('starts unknown', () {
      expect(SessionCubit().state, SessionStatus.unknown);
    });

    blocTest<SessionCubit, SessionStatus>(
      'started ends signed out',
      build: SessionCubit.new,
      act: (cubit) => cubit.started(),
      expect: () => [SessionStatus.signedOut],
    );

    blocTest<SessionCubit, SessionStatus>(
      'signIn then signOut',
      build: SessionCubit.new,
      act: (cubit) => cubit
        ..signIn()
        ..signOut(),
      expect: () => [SessionStatus.signedIn, SessionStatus.signedOut],
    );
  });
}
