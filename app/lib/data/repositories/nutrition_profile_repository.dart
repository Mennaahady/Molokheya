import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/nutrition_profile.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart';

/// Local to the signed-in account, same as weeklyPlan/shoppingList — never
/// public, never shared across users.
class NutritionProfileRepository {
  final FirestoreService _firestore;

  NutritionProfileRepository(this._firestore);

  Stream<NutritionProfile?> watch(String uid) =>
      _firestore.nutritionProfileDoc(uid).snapshots().map((snapshot) => snapshot.data());

  Future<void> save(String uid, NutritionProfile profile) => _firestore.nutritionProfileDoc(uid).set(profile);

  /// Deletes only the nutrition profile document — the weekly plan and
  /// shopping list live in entirely separate documents and are never
  /// touched by this, matching the requirement that deleting a nutrition
  /// profile must not delete saved recipes or the weekly plan.
  Future<void> delete(String uid) => _firestore.nutritionProfileDoc(uid).delete();
}

final nutritionProfileRepositoryProvider = Provider<NutritionProfileRepository>(
  (ref) => NutritionProfileRepository(ref.watch(firestoreServiceProvider)),
);

final nutritionProfileProvider = StreamProvider<NutritionProfile?>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(nutritionProfileRepositoryProvider).watch(uid);
});
