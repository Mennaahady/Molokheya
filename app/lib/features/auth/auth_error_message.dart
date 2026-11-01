import 'package:firebase_auth/firebase_auth.dart';

import '../../l10n/app_localizations.dart';

/// Present known authentication failures in the selected language. Provider
/// messages can contain English details or account data and stay out of the UI.
String authErrorMessage(Object error, AppLocalizations l10n) {
  if (error is! FirebaseAuthException) return l10n.authSignInFailed;
  return switch (error.code) {
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'wrong-password' ||
    'user-not-found' =>
      l10n.authInvalidCredentials,
    'invalid-email' => l10n.authInvalidEmail,
    'email-already-in-use' => l10n.authEmailInUse,
    'network-request-failed' => l10n.authNetworkError,
    'too-many-requests' => l10n.authTooManyAttempts,
    'user-disabled' => l10n.authAccountDisabled,
    'weak-password' => l10n.authPasswordNeedsLetterAndNumber,
    _ => l10n.authSignInFailed,
  };
}
