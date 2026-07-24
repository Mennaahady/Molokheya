import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firestore_service.dart';
import 'meal_repository.dart';

/// Tracks whether an account has completed the required sign-up phone OTP
/// step — the marker document's mere existence is the signal, matching
/// [FreeTrialRepository]'s pattern. Unlike the free trial marker this one
/// is update-allowed (not create-only), so a future "change phone number"
/// flow can overwrite it without a rules change.
class PhoneVerificationRepository {
  final FirestoreService _firestore;

  PhoneVerificationRepository(this._firestore);

  Stream<bool> isVerified(String uid) =>
      _firestore.phoneVerificationDoc(uid).snapshots().map((snapshot) => snapshot.exists);

  Future<void> markVerified(String uid, {required String phoneNumber}) {
    return _firestore.phoneVerificationDoc(uid).set({
      'phone_number': phoneNumber,
      'verified_at': DateTime.now().toIso8601String(),
    });
  }
}

final phoneVerificationRepositoryProvider = Provider<PhoneVerificationRepository>(
  (ref) => PhoneVerificationRepository(ref.watch(firestoreServiceProvider)),
);
