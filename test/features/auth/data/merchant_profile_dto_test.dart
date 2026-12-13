import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/auth/data/merchant_profile_dto.dart';

void main() {
  test('parses the seeded users doc, null logo included', () {
    final dto = MerchantProfileDto.fromMap({
      'email': 'shop@example.com',
      'name': 'Iphone Store',
      'role': 'merchant',
      'merchantId': 'MC-0002',
      'merchantCode': 'MC-0002',
      'logoUrl': null,
    });

    expect(dto.name, 'Iphone Store');
    expect(dto.merchantCode, 'MC-0002');
    expect(dto.email, 'shop@example.com');
    expect(dto.logoUrl, isNull);
  });

  test('throws FormatException when a required field is missing', () {
    expect(
      () => MerchantProfileDto.fromMap({'name': 'Iphone Store'}),
      throwsFormatException,
    );
    expect(
      () => MerchantProfileDto.fromMap({'name': '', 'merchantCode': 'MC-1'}),
      throwsFormatException,
    );
  });
}
