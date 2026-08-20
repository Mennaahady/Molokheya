import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cooked_meal_entry.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart';

/// Local to the signed-in account, same scoping as every other per-user
/// collection in this app.
class CookedMealRepository {
  final FirestoreService _firestore;

  CookedMealRepository(this._firestore);

  /// Most-recently-cooked first — the natural order for a History screen.
  Stream<List<CookedMealEntry>> watchAll(String uid) => _firestore
      .cookedMeals(uid)
      .orderBy('cooked_at', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  /// Logs a new "cooked" entry (unrated) and returns it so the caller has
  /// the generated id on hand to immediately offer a rating.
  Future<CookedMealEntry> logCooked(String uid, String mealId) async {
    final entry = CookedMealEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      mealId: mealId,
      cookedAt: DateTime.now(),
    );
    await _firestore.cookedMeals(uid).doc(entry.id).set(entry);
    return entry;
  }

  Future<void> setRating(String uid, String entryId, int rating) =>
      _firestore.cookedMeals(uid).doc(entryId).update({'rating': rating});
}

final cookedMealRepositoryProvider = Provider<CookedMealRepository>(
  (ref) => CookedMealRepository(ref.watch(firestoreServiceProvider)),
);

final cookedMealsProvider = StreamProvider<List<CookedMealEntry>>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(cookedMealRepositoryProvider).watchAll(uid);
});
