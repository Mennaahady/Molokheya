import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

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
  /// The nonce dance is Apple's, not ours: it wants a SHA-256 hash of a
  /// random string, then returns the raw string in the identity token so
  /// Firebase can verify the credential was minted for this request and
  /// not replayed. Firebase needs the unhashed value, Apple gets the hash.
  /// Returns true for a brand-new account, same as [signInWithGoogle].
  Future<bool> signInWithApple() async {
    final rawNonce = _randomNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
    );

    final oauth = OAuthProvider('apple.com').credential(
      idToken: credential.identityToken,
      rawNonce: rawNonce,
    );
    UserCredential result;
    try {
      result = await _auth.signInWithCredential(oauth);
    } on FirebaseAuthException catch (e) {
      // Firebase's own wording for a rejected Apple token ("Invalid OAuth
      // response from apple.com") does not say which of audience, nonce or
      // expiry was wrong, so say it. Nothing here is secret: no token is
      // printed, only who it was issued for and whether the nonce matched.
      // Added 2026-10-14 while Apple sign-in was failing on TestFlight.
      final ours = 'Firebase refused the Apple sign-in (code ${e.code}; '
          '${appleTokenSummary(credential.identityToken, hashedNonce)})';
      // Second route, also while this is being tracked down: Firebase's own
      // Apple flow, which makes its own nonce and passes the authorisation
      // code as well. If this one works and the one above does not, the
      // fault is in how the token is handed over; if both fail it is in
      // the project's Apple configuration.
      try {
        final provider = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        result = await _auth.signInWithProvider(provider);
      } on FirebaseAuthException catch (second) {
        throw AppleSignInDiagnostic(
          '$ours. The built-in Firebase Apple flow also failed (code ${second.code}: '
          '${second.message ?? 'no message'})',
        );
      }
    }

    // Apple sends the name only on the very first authorisation, and never
    // again. Firebase does not store it for us, so if we do not capture it
    // here the account is permanently nameless.
    final isNewUser = result.additionalUserInfo?.isNewUser ?? false;
    final given = credential.givenName;
    final family = credential.familyName;
    if (isNewUser && (given != null || family != null)) {
      final name = [given, family].whereType<String>().join(' ').trim();
      if (name.isNotEmpty) {
        await result.user?.updateDisplayName(name);
      }
    }
    return isNewUser;
  }

  /// Apple's flow only exists on Apple platforms. Showing the button
  /// anywhere else would offer a sign-in that cannot complete.
  static bool get supportsAppleSignIn =>
      !kIsWeb && (Platform.isIOS || Platform.isMacOS);

  /// A cryptographically random string for [signInWithApple]'s nonce.
  String _randomNonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
    final rand = Random.secure();
    return List.generate(length, (_) => chars[rand.nextInt(chars.length)])
        .join();
  }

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

/// A sign-in failure whose message is meant to be read as it is.
class AppleSignInDiagnostic implements Exception {
  final String message;

  const AppleSignInDiagnostic(this.message);

  @override
  String toString() => message;
}

/// Who an Apple identity token was issued for, and whether it carries the
/// nonce we sent, without exposing the token itself. Safe to show.
String appleTokenSummary(String? identityToken, String expectedNonce, {DateTime? now}) {
  if (identityToken == null || identityToken.isEmpty) {
    return 'no identity token';
  }
  final parts = identityToken.split('.');
  if (parts.length != 3) return 'identity token is not a JWT';
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    ) as Map<String, dynamic>;
    final exp = payload['exp'];
    final minutesLeft = exp is int
        ? DateTime.fromMillisecondsSinceEpoch(exp * 1000)
            .difference(now ?? DateTime.now())
            .inMinutes
        : null;
    return 'aud ${payload['aud']}; iss ${payload['iss']}; '
        'nonce ${payload['nonce'] == expectedNonce ? 'matches' : 'differs'}; '
        'expires in ${minutesLeft ?? '?'} min';
  } catch (_) {
    return 'identity token could not be read';
  }
}
