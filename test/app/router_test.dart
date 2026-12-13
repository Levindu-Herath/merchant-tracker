import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/router.dart';
import 'package:merchant_tracker/app/session_cubit.dart';

void main() {
  group('authRedirect', () {
    test('unknown session holds on splash', () {
      expect(authRedirect(SessionStatus.unknown, '/dashboard'), '/splash');
      expect(authRedirect(SessionStatus.unknown, '/splash'), isNull);
    });

    test('signed out allows only login and forgot password', () {
      expect(authRedirect(SessionStatus.signedOut, '/login'), isNull);
      expect(authRedirect(SessionStatus.signedOut, '/forgot-password'), isNull);
      expect(authRedirect(SessionStatus.signedOut, '/orders/CF1'), '/login');
      expect(authRedirect(SessionStatus.signedOut, '/splash'), '/login');
    });

    test('signed in leaves splash and auth pages for the dashboard', () {
      expect(authRedirect(SessionStatus.signedIn, '/login'), '/dashboard');
      expect(authRedirect(SessionStatus.signedIn, '/splash'), '/dashboard');
      expect(authRedirect(SessionStatus.signedIn, '/orders/CF1'), isNull);
    });
  });
}
