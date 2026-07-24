import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/entitlement.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart';

/// Local to the signed-in account, same pattern as nutritionProfile/
/// weeklyPlan/shoppingList — never public. This is also what makes
/// entitlement checks work offline: Firestore's own client-side cache
/// serves the last-synced value immediately, before any network round
/// trip, so [watch] keeps emitting the last-verified entitlement even with
/// no connectivity.
class SubscriptionRepository {
  final FirestoreService _firestore;

  SubscriptionRepository(this._firestore);

  Stream<Entitlement?> watch(String uid) =>
      _firestore.subscriptionDoc(uid).snapshots().map((snapshot) => snapshot.data());

  Future<void> save(String uid, Entitlement entitlement) =>
      _firestore.subscriptionDoc(uid).set(entitlement);
}

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => SubscriptionRepository(ref.watch(firestoreServiceProvider)),
);

final rawEntitlementProvider = StreamProvider<Entitlement?>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(subscriptionRepositoryProvider).watch(uid);
});
