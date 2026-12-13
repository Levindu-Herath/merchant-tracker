import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/services/remember_me_store.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockPrefs extends Mock implements SharedPreferencesAsync {}

void main() {
  late _MockPrefs prefs;
  late RememberMeStore store;

  setUp(() {
    prefs = _MockPrefs();
    store = RememberMeStore(prefs);
  });

  test('is off when nothing is stored', () async {
    when(() => prefs.getBool('remember_me')).thenAnswer((_) async => null);

    expect(await store.isEnabled(), isFalse);
  });

  test('reads the stored value', () async {
    when(() => prefs.getBool('remember_me')).thenAnswer((_) async => true);

    expect(await store.isEnabled(), isTrue);
  });

  test('saves and clears the choice', () async {
    when(() => prefs.setBool(any(), any())).thenAnswer((_) async {});
    when(() => prefs.remove(any())).thenAnswer((_) async {});

    await store.setEnabled(true);
    await store.clear();

    verify(() => prefs.setBool('remember_me', true)).called(1);
    verify(() => prefs.remove('remember_me')).called(1);
  });
}
