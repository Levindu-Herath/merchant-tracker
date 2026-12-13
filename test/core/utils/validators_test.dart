import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/utils/validators.dart';

void main() {
  group('email', () {
    test('required', () {
      expect(Validators.email(null), 'Enter your email.');
      expect(Validators.email('   '), 'Enter your email.');
    });

    test('format', () {
      for (final bad in ['shop', 'shop@', '@example.com', 'a b@c.d', 'a@b']) {
        expect(
          Validators.email(bad),
          'Enter a valid email address.',
          reason: bad,
        );
      }
    });

    test('valid, surrounding spaces allowed', () {
      expect(Validators.email('shop@example.com'), isNull);
      expect(Validators.email(' you+merchant@gmail.com '), isNull);
    });
  });

  test('password is required', () {
    expect(Validators.password(''), 'Enter your password.');
    expect(Validators.password(null), 'Enter your password.');
    expect(Validators.password(' '), isNull);
  });
}
