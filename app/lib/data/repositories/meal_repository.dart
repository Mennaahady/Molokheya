import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/meal.dart';
import '../services/firestore_service.dart';

/// Meals change rarely, so fetch once and cache in memory rather than
/// keeping a live listener open.
class MealRepository {
  final FirestoreService _firestore;
  List<Meal>? _cache;

  MealRepository(this._firestore);

  Future<List<Meal>> fetchAll() async {
    final cached = _cache;
    if (cached != null) return cached;
    final snapshot = await _firestore.meals.get();
    final meals = snapshot.docs.map((doc) => doc.data()).toList();
    _cache = meals;
    return meals;
  }
}

final firestoreServiceProvider = Provider<FirestoreService>((ref) => FirestoreService());

final mealRepositoryProvider =
    Provider<MealRepository>((ref) => MealRepository(ref.watch(firestoreServiceProvider)));

final mealsProvider = FutureProvider<List<Meal>>(
  (ref) => ref.watch(mealRepositoryProvider).fetchAll(),
);

final mealByIdProvider = Provider.family<Meal?, String>((ref, id) {
  final meals = ref.watch(mealsProvider).asData?.value ?? const [];
  for (final meal in meals) {
    if (meal.id == id) return meal;
  }
  return null;
});
