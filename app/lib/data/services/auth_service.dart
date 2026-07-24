import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
