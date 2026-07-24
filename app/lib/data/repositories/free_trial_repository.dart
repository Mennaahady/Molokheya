import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firestore_service.dart';
import 'meal_repository.dart';

/// Tracks whether an account has ever claimed its one-time free trial —
/// the marker document's mere existence is the signal, matching
/// [PromoCodeRepository]'s "already redeemed" pattern. Firestore rules only
/// allow *creating* this doc, never updating or deleting it, so once
/// claimed it can't be claimed again through the app.
class FreeTrialRepository {
  final FirestoreService _firestore;

  FreeTrialRepository(this._firestore);

  Stream<bool> hasClaimed(String uid) =>
      _firestore.freeTrialDoc(uid).snapshots().map((snapshot) => snapshot.exists);

  /// Returns true if this call actually claimed the trial (it hadn't been
  /// claimed before); false if it was already claimed. A transaction makes
  /// the check-then-create atomic, so this can't be raced into granting
  /// two trials.
  Future<bool> claim(String uid) {
    return FirebaseFirestore.instance.runTransaction<bool>((transaction) async {
      final ref = _firestore.freeTrialDoc(uid);
      final snapshot = await transaction.get(ref);
      if (snapshot.exists) return false;

      transaction.set(ref, {'claimed_at': DateTime.now().toIso8601String()});
      return true;
    });
  }
}

final freeTrialRepositoryProvider = Provider<FreeTrialRepository>(
  (ref) => FreeTrialRepository(ref.watch(firestoreServiceProvider)),
);
