import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'merchant_profile_dto.dart';

/// The parts of a Firebase user the repository needs.
typedef AuthAccount = ({String uid, String? email});

/// Raw calls to Firebase Auth and Firestore. Throws whatever Firebase throws;
/// [AuthRepositoryImpl] maps those to failures.
abstract interface class AuthRemoteDataSource {
  /// Signs in and returns the account.
  Future<AuthAccount> signIn(String email, String password);

  /// Custom claims on the current user's ID token.
  Future<Map<String, Object?>> claims({required bool forceRefresh});

  /// Loads `users/{uid}`, or null when the document does not exist.
  Future<MerchantProfileDto?> fetchProfile(String uid);

  /// Signs out on this device.
  Future<void> signOut();

  /// Sends the password reset email.
  Future<void> sendPasswordReset(String email);

  /// Emits the account on sign-in and null on sign-out.
  Stream<AuthAccount?> accountChanges();

  /// The current ID token, or null when signed out.
  Future<String?> idToken({required bool forceRefresh});
}

/// [AuthRemoteDataSource] backed by Firebase.
class FirebaseAuthRemoteDataSource implements AuthRemoteDataSource {
  /// Creates the data source.
  FirebaseAuthRemoteDataSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static AuthAccount _account(User user) => (uid: user.uid, email: user.email);

  User get _requireUser =>
      _auth.currentUser ??
      (throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user.',
      ));

  @override
  Future<AuthAccount> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    return _account(user);
  }

  @override
  Future<Map<String, Object?>> claims({required bool forceRefresh}) async {
    final result = await _requireUser.getIdTokenResult(forceRefresh);
    return Map<String, Object?>.from(result.claims ?? const {});
  }

  @override
  Future<MerchantProfileDto?> fetchProfile(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    final data = snapshot.data();
    return data == null ? null : MerchantProfileDto.fromMap(data);
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  @override
  Stream<AuthAccount?> accountChanges() => _auth.authStateChanges().map(
    (user) => user == null ? null : _account(user),
  );

  @override
  Future<String?> idToken({required bool forceRefresh}) async =>
      _auth.currentUser?.getIdToken(forceRefresh);
}
