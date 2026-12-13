import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/widgets/gradient_button.dart';
import 'package:merchant_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:merchant_tracker/features/auth/presentation/pages/login_page.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

void main() {
  late _MockAuthBloc bloc;

  setUpAll(() => registerFallbackValue(const AuthStarted()));

  setUp(() => bloc = _MockAuthBloc());

  Future<void> pump(WidgetTester tester, AuthState state) async {
    whenListen(bloc, const Stream<AuthState>.empty(), initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AuthBloc>.value(
          value: bloc,
          child: const LoginPage(),
        ),
      ),
    );
  }

  Future<void> tapLogIn(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(LoginPage.submitKey));
    await tester.tap(find.byKey(LoginPage.submitKey));
    await tester.pump();
  }

  group('validation', () {
    testWidgets('empty form shows both messages and sends nothing', (
      tester,
    ) async {
      await pump(tester, const Unauthenticated());

      await tapLogIn(tester);

      expect(find.text('Enter your email.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);
      verifyNever(() => bloc.add(any()));
    });

    testWidgets('a malformed email is rejected', (tester) async {
      await pump(tester, const Unauthenticated());

      await tester.enterText(find.byKey(LoginPage.emailKey), 'shop@');
      await tester.enterText(find.byKey(LoginPage.passwordKey), 'pw');
      await tapLogIn(tester);

      expect(find.text('Enter a valid email address.'), findsOneWidget);
      verifyNever(() => bloc.add(any()));
    });

    testWidgets('a valid form sends LoginRequested with Remember Me', (
      tester,
    ) async {
      await pump(tester, const Unauthenticated());

      await tester.enterText(
        find.byKey(LoginPage.emailKey),
        ' shop@example.com ',
      );
      await tester.enterText(find.byKey(LoginPage.passwordKey), 'pw');
      await tester.tap(find.byKey(LoginPage.rememberKey));
      await tapLogIn(tester);

      verify(
        () => bloc.add(
          const LoginRequested(
            email: 'shop@example.com',
            password: 'pw',
            rememberMe: true,
          ),
        ),
      ).called(1);
    });
  });

  testWidgets('while loading the button spins, is disabled and ignores taps', (
    tester,
  ) async {
    await pump(tester, const AuthInProgress());

    final button = tester.widget<GradientButton>(
      find.byKey(LoginPage.submitKey),
    );
    expect(button.loading, isTrue);
    expect(button.enabled, isFalse);
    expect(
      find.descendant(
        of: find.byKey(LoginPage.submitKey),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    await tapLogIn(tester);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('show/hide toggles the password', (tester) async {
    await pump(tester, const Unauthenticated());
    bool obscured() => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(LoginPage.passwordKey),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  group('errors under the form', () {
    testWidgets('wrong credentials show the generic message', (tester) async {
      await pump(tester, const Unauthenticated(InvalidCredentialsFailure()));

      expect(find.text('Invalid email or password.'), findsOneWidget);
    });

    testWidgets('too many attempts links to reset password', (tester) async {
      await pump(tester, const Unauthenticated(TooManyAttemptsFailure()));

      expect(
        find.text(
          'Too many attempts. Wait a few minutes or reset your password.',
        ),
        findsOneWidget,
      );
      expect(find.text('Reset password'), findsOneWidget);
    });

    testWidgets('offline shows the offline message', (tester) async {
      await pump(tester, const Unauthenticated(NoConnectionFailure()));

      expect(
        find.text("You're offline. Check your connection and try again."),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    });

    testWidgets('no failure, no error text', (tester) async {
      await pump(tester, const Unauthenticated());

      expect(find.byIcon(Icons.error_outline), findsNothing);
    });
  });

  testWidgets('the Figma typo is fixed', (tester) async {
    await pump(tester, const Unauthenticated());

    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.textContaining('Frogot'), findsNothing);
  });
}
