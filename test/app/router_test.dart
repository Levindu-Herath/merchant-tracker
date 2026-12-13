import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/router.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/features/auth/presentation/bloc/auth_bloc.dart';

import '../features/auth/auth_fixtures.dart';

void main() {
  group('authRedirect', () {
    test('unknown session holds on splash', () {
      expect(authRedirect(const AuthUnknown(), '/dashboard'), '/splash');
      expect(authRedirect(const AuthUnknown(), '/login'), '/splash');
      expect(authRedirect(const AuthUnknown(), '/splash'), isNull);
    });

    test('offline restore holds on splash and never goes to login', () {
      const offline = AuthOffline(OfflineFailure());
      expect(authRedirect(offline, '/splash'), isNull);
      expect(authRedirect(offline, '/login'), '/splash');
      expect(authRedirect(offline, '/orders/CF1'), '/splash');
    });

    test('signed out allows only login and forgot password', () {
      const out = Unauthenticated();
      expect(authRedirect(out, '/login'), isNull);
      expect(authRedirect(out, '/forgot-password'), isNull);
      expect(authRedirect(out, '/orders/CF1'), '/login');
      expect(authRedirect(out, '/splash'), '/login');
    });

    test('a running login stays on the login page', () {
      expect(authRedirect(const AuthInProgress(), '/login'), isNull);
    });

    test('signed in leaves splash and auth pages for the dashboard', () {
      const signedIn = Authenticated(testMerchant);
      expect(authRedirect(signedIn, '/login'), '/dashboard');
      expect(authRedirect(signedIn, '/splash'), '/dashboard');
      expect(authRedirect(signedIn, '/orders/CF1'), isNull);
    });
  });
}
