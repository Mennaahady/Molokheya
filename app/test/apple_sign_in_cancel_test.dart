import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/services/auth_service.dart';

/// Dismissing Apple's sheet is not a failure and must not show a red
/// message, which is what the sign-in screen does with this answer.
void main() {
  test('closing the Apple sheet is a cancellation, whichever code the SDK uses', () {
    for (final code in [
      'canceled',
      'cancelled',
      'web-context-canceled',
      'web-context-cancelled',
      'popup-closed-by-user',
    ]) {
      expect(
        AuthService.isAppleSignInCancelled(FirebaseAuthException(code: code)),
        isTrue,
        reason: code,
      );
    }
  });

  test('a refused credential is not a cancellation', () {
    expect(
      AuthService.isAppleSignInCancelled(FirebaseAuthException(code: 'invalid-credential')),
      isFalse,
    );
    expect(
      AuthService.isAppleSignInCancelled(FirebaseAuthException(code: 'network-request-failed')),
      isFalse,
    );
  });

  test('something that is not a Firebase error is not a cancellation', () {
    expect(AuthService.isAppleSignInCancelled(Exception('boom')), isFalse);
    expect(AuthService.isAppleSignInCancelled('canceled'), isFalse);
  });
}
