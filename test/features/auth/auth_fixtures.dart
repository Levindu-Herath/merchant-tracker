import 'package:firebase_auth/firebase_auth.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/core/services/remember_me_store.dart';
import 'package:merchant_tracker/features/auth/data/auth_remote_data_source.dart';
import 'package:merchant_tracker/features/auth/data/merchant_profile_dto.dart';
import 'package:merchant_tracker/features/auth/domain/auth_repository.dart';
import 'package:merchant_tracker/features/auth/domain/merchant_user.dart';
import 'package:mocktail/mocktail.dart';

/// Mock of the Firebase data source.
class MockAuthRemote extends Mock implements AuthRemoteDataSource {}

/// Mock of the repository, for bloc tests that do not need real mapping.
class MockAuthRepository extends Mock implements AuthRepository {}

/// Mock of the Remember Me store.
class MockRememberMeStore extends Mock implements RememberMeStore {}

/// The seeded merchant's Firebase account.
const testAccount = (uid: 'uid-1', email: 'shop@example.com');

/// Claims the seed script sets on the merchant.
const merchantClaims = <String, Object?>{
  'role': 'merchant',
  'merchantId': 'MC-0002',
};

/// The merchant's `users/{uid}` document.
const testProfile = MerchantProfileDto(
  name: 'Iphone Store',
  merchantCode: 'MC-0002',
  email: 'shop@example.com',
);

/// The user the repository should build from the above.
const testMerchant = MerchantUser(
  uid: 'uid-1',
  email: 'shop@example.com',
  name: 'Iphone Store',
  merchantId: 'MC-0002',
  merchantCode: 'MC-0002',
  logoUrl: null,
  role: UserRole.merchant,
);

/// A Firebase Auth error with [code].
FirebaseAuthException authError(String code) =>
    FirebaseAuthException(code: code);

/// Firestore offline error, as thrown for a server read or a cache miss.
FirebaseException firestoreUnavailable() =>
    FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');

/// The failure inside [r], or null for Ok.
Failure? failureOf<T>(Result<T> r) => switch (r) {
  Ok() => null,
  Err(:final failure) => failure,
};

/// Stubs [remote] as signed in and online with the seeded merchant.
void stubOnline(
  MockAuthRemote remote, {
  Map<String, Object?> claims = merchantClaims,
}) {
  when(() => remote.currentAccount()).thenReturn(testAccount);
  when(() => remote.signIn(any(), any())).thenAnswer((_) async => testAccount);
  when(() => remote.claims(forceRefresh: any(named: 'forceRefresh')))
      .thenAnswer((_) async => claims);
  when(() => remote.fetchProfile(any(), fromCache: any(named: 'fromCache')))
      .thenAnswer((_) async => testProfile);
  when(() => remote.signOut()).thenAnswer((_) async {});
}

/// Stubs [remote] as signed in but offline. Cached claims are readable;
/// the profile comes from the cache only when [profileCached] is true.
void stubOffline(MockAuthRemote remote, {required bool profileCached}) {
  stubOnline(remote);
  when(() => remote.fetchProfile(any(), fromCache: false))
      .thenThrow(firestoreUnavailable());
  if (profileCached) {
    when(() => remote.fetchProfile(any(), fromCache: true))
        .thenAnswer((_) async => testProfile);
  } else {
    when(() => remote.fetchProfile(any(), fromCache: true))
        .thenThrow(firestoreUnavailable());
  }
}
