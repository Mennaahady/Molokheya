import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../repositories/phone_verification_repository.dart';

/// Real accounts (email/password + Google) so each person's weekly plan and
/// shopping list are tied to them, not to a single device. The rest of the
/// app treats `currentUid` as opaque — it doesn't care which provider a user
/// signed in with.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  String get currentUid {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('currentUid read while no user is signed in.');
    }
    return user.uid;
  }

  Future<void> signUpWithEmail({required String email, required String password}) {
    return _auth.createUserWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signInWithEmail({required String email, required String password}) {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return; // user cancelled the picker
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    if (await _googleSignIn.isSignedIn()) {
      await _googleSignIn.signOut();
    }
    await _auth.signOut();
  }

  /// Starts the required sign-up phone-OTP step for the already-signed-in
  /// user (email/password or Google) — this links a phone credential to
  /// the existing account, it never creates a separate one.
  /// [verificationCompleted] fires on Android when the SMS is retrieved
  /// automatically, without the user typing a code; the caller should link
  /// the credential immediately when that happens. [codeSent] fires once
  /// the SMS has been dispatched, carrying the id needed to build a
  /// [PhoneAuthProvider] credential from the code the user types.
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(PhoneAuthCredential credential) verificationCompleted,
    required void Function(FirebaseAuthException error) verificationFailed,
    required void Function(String verificationId) codeSent,
  }) {
    return _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: verificationCompleted,
      verificationFailed: verificationFailed,
      codeSent: (verificationId, resendToken) => codeSent(verificationId),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<void> linkPhoneCredential(PhoneAuthCredential credential) {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('linkPhoneCredential called while no user is signed in.');
    }
    return user.linkWithCredential(credential);
  }
}

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final currentUserProvider = StreamProvider<User?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges,
);

/// Only safe to read once the app has confirmed a user is signed in (see the
/// gating in app.dart) — throws otherwise, deliberately, since a screen that
/// reads this while signed out has a real bug to fix, not a null to guard.
final currentUidProvider = Provider<String>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null) {
    throw StateError('currentUidProvider read while no user is signed in.');
  }
  return user.uid;
});

/// Whether the signed-in account has completed the required sign-up phone
/// OTP step — see app.dart, which gates the whole app on this being true.
final phoneVerifiedProvider = StreamProvider<bool>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(phoneVerificationRepositoryProvider).isVerified(uid);
});
