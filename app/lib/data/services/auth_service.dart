import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../firebase_options.dart';

/// Real accounts (email/password, Google, and Apple on Apple platforms) so
/// each person's weekly plan and
/// shopping list are tied to them, not to a single device. The rest of the
/// app treats `currentUid` as opaque — it doesn't care which provider a user
/// signed in with.
/// Thrown when Firebase wants a fresh sign-in before deleting an account.
class AccountDeletionNeedsRecentLogin implements Exception {
  const AccountDeletionNeedsRecentLogin();
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // The iOS client id is passed explicitly rather than left for the plugin
  // to read out of GoogleService-Info.plist. That file is gitignored, so it
  // is simply absent on the cloud Mac that builds our IPAs — and the plugin
  // does not fail loudly when it cannot find it: sign-in just never returns.
  // firebase_options.dart already carries the same id, and it is a public
  // client identifier, not a secret.
  //
  // Android reads its id from google-services.json at build time and web is
  // configured in index.html, so both must be left null here.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: !kIsWeb && Platform.isIOS
        ? DefaultFirebaseOptions.ios.iosClientId
        : null,
  );

  Stream<User?> get authStateChanges => _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  String get currentUid {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('currentUid read while no user is signed in.');
    }
    return user.uid;
  }

  /// A guest is a Firebase anonymous account: it holds the person's plan on
  /// this phone and nothing else. The billing and assistant Workers refuse
  /// anonymous tokens on purpose (a script could mint unlimited anonymous
  /// accounts, each with its own free trial and daily allowance), so a guest
  /// has to make a real account before Molokheya+, a promo code or the
  /// assistant.
  Future<void> signInAsGuest() => _auth.signInAnonymously();

  bool get isGuest => _auth.currentUser?.isAnonymous ?? false;

  /// Turns the guest into a real account without changing the uid, so the
  /// plan they built is still theirs. Each method refreshes the ID token at
  /// the end: the Workers read the sign-in provider out of it, and a token
  /// minted before the link would still say "anonymous" for up to an hour.
  Future<void> linkWithEmail({required String email, required String password}) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No guest account to link.');
    await user.linkWithCredential(
        EmailAuthProvider.credential(email: email, password: password));
    await user.getIdToken(true);
  }

  Future<bool> linkWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No guest account to link.');
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return false; // cancelled
    final googleAuth = await googleUser.authentication;
    await user.linkWithCredential(GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    ));
    await user.getIdToken(true);
    return true;
  }

  Future<bool> linkWithApple() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No guest account to link.');
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    await user.linkWithProvider(provider);
    await user.getIdToken(true);
    return true;
  }

  Future<void> signUpWithEmail(
      {required String email, required String password}) {
    return _auth.createUserWithEmailAndPassword(
        email: email, password: password);
  }

  Future<void> signInWithEmail(
      {required String email, required String password}) {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Firebase sends the recovery link; the app never receives a reset token.
  /// Use the same completion message for unknown addresses to avoid exposing
  /// whether someone has an account, including projects without enumeration protection.
  Future<void> sendPasswordReset(
      {required String email, required String languageCode}) async {
    await _auth.setLanguageCode(languageCode == 'ar' ? 'ar' : 'en');
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  }

  Future<void> sendEmailVerification({required String languageCode}) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No signed-in account.');
    await _auth.setLanguageCode(languageCode.startsWith('ar') ? 'ar' : 'en');
    await user.sendEmailVerification();
  }

  Future<bool> reloadEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final current = _auth.currentUser;
    if (current == null || current.uid != user.uid) return false;
    await current.getIdToken(true);
    return current.emailVerified;
  }

  /// Returns true when this created a brand-new account, which the caller
  /// needs in order to tell a first sign-up from a returning user. The UI's
  /// own sign-up/sign-in toggle cannot answer that: these buttons sit on
  /// both tabs, so a new account is routinely made while the toggle says
  /// "sign in".
  Future<bool> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return false; // user cancelled the picker
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final result = await _auth.signInWithCredential(credential);
    return result.additionalUserInfo?.isNewUser ?? false;
  }

  /// Sign in with Apple.
  ///
  /// Required rather than optional: App Review guideline 4.8 says an app
  /// offering a third-party login and requiring an account must also offer
  /// this, and Molokheya does both. Only reachable on Apple platforms, see
  /// [supportsAppleSignIn].
  ///
  /// Goes through Firebase's own Apple flow. An earlier version fetched the
  /// identity token with the sign_in_with_apple package and handed it to
  /// Firebase with a nonce of our own. Apple and the nonce were both right
  /// (audience com.molokheya.app, nonce matched, token fresh) and Firebase
  /// still answered invalid-credential on every TestFlight build, while its
  /// own flow, which also passes the authorisation code, signed in at once.
  /// So that is the one route (2026-10-15).
  ///
  /// Returns true for a brand-new account, same as [signInWithGoogle].
  /// Throws a [FirebaseAuthException] with a cancellation code when the
  /// person dismisses the Apple sheet; see [isAppleSignInCancelled].
  Future<bool> signInWithApple() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final result = await _auth.signInWithProvider(provider);
    return result.additionalUserInfo?.isNewUser ?? false;
  }

  /// Whether [error] is just the person closing the Apple sheet, which is
  /// not worth an error message.
  static bool isAppleSignInCancelled(Object error) =>
      error is FirebaseAuthException &&
      const {
        'canceled',
        'cancelled',
        'web-context-canceled',
        'web-context-cancelled',
        'popup-closed-by-user',
      }.contains(error.code);

  /// Apple's flow only exists on Apple platforms. Showing the button
  /// anywhere else would offer a sign-in that cannot complete.
  static bool get supportsAppleSignIn =>
      !kIsWeb && (Platform.isIOS || Platform.isMacOS);

  /// A fresh ID token for the signed-in user, or null when signed out.
  Future<String?> currentIdToken() async => _auth.currentUser?.getIdToken();

  /// Deletes the Firebase Auth user. Call only after the account's
  /// Firestore data is already gone.
  ///
  /// Firebase refuses this when the sign-in is not recent, which is
  /// deliberate on their part: deleting an account is exactly the action
  /// someone who picked up an unlocked phone would take. The caller is
  /// expected to surface [AccountDeletionNeedsRecentLogin] as "sign out,
  /// sign back in, try again" rather than as a failure.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw const AccountDeletionNeedsRecentLogin();
      }
      rethrow;
    }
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

/// True while the person is using the app as a guest. Re-emits when the guest
/// links an account, because [AuthService.authStateChanges] is userChanges().
final isGuestProvider = Provider<bool>(
    (ref) => ref.watch(currentUserProvider).valueOrNull?.isAnonymous ?? false);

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
