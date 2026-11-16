import '../services/billing_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enums.dart';
import '../models/meal.dart';
import '../services/firestore_service.dart';
import 'catalog_cache.dart';

/// Meals change rarely, so fetch once and cache in memory rather than
/// keeping a live listener open.
class MealRepository {
  final FirestoreService _firestore;
  List<Meal>? _cache;
  List<Meal>? _worldCache;
  final CatalogCache _saved;

  MealRepository(this._firestore, {CatalogCache? saved}) : _saved = saved ?? CatalogCache();

  Future<List<Meal>> fetchAll() async {
    final cached = _cache;
    if (cached != null) return cached;
    try {
      final snapshot = await _firestore.meals.get();
      final meals = snapshot.docs.map((doc) => doc.data()).toList();
      _cache = meals;
      _saved.save('meals', meals);
      return meals;
    } catch (_) {
      // The live read failed: fall back to the copy from the last good read.
      // Not kept in memory, so the next call asks the server again.
      final saved = await _saved.load('meals');
      if (saved != null) return saved;
      rethrow;
    }
  }

  /// The World Kitchens dishes, from their own `world_meals`
  /// collection. They are optional by design: if the collection cannot be
  /// read (offline, rules not deployed yet, nothing seeded) this returns an
  /// empty list rather than throwing, so the Egyptian app is never affected.
  /// An empty result is not cached, so a later call can still succeed.
  Future<List<Meal>> fetchWorld() async {
    final cached = _worldCache;
    if (cached != null) return cached;
    try {
      final snapshot = await _firestore.worldMeals.get();
      final meals = [
        for (final doc in snapshot.docs)
          // A record whose cuisine is missing or says egyptian would be
          // shown in the Egyptian catalogue's place, so it is dropped.
          if (doc.data().cuisine != Cuisine.egyptian) doc.data(),
      ];
      if (meals.isNotEmpty) {
        _worldCache = meals;
        _saved.save('world', meals);
      }
      return meals;
    } catch (_) {
      return await _saved.load('world') ?? const [];
    }
  }
}

final firestoreServiceProvider = Provider<FirestoreService>(
    (ref) => FirestoreService(billing: ref.watch(billingClientProvider)));

final mealRepositoryProvider = Provider<MealRepository>(
    (ref) => MealRepository(ref.watch(firestoreServiceProvider)));

final mealsProvider = FutureProvider<List<Meal>>(
  (ref) => ref.watch(mealRepositoryProvider).fetchAll(),
);

/// The World Kitchens dishes, or an empty list when they cannot be
/// read. Never throws.
///
/// Browse, Surprise me, the budget finder and the plan generator keep
/// reading [mealsProvider], which stays the Egyptian catalogue only, so none
/// of them changes unless a screen passes it a different pool.
final worldMealsProvider = FutureProvider<List<Meal>>((ref) async {
  try {
    return await ref.watch(mealRepositoryProvider).fetchWorld();
  } catch (_) {
    return const [];
  }
});

/// Egyptian plus World Kitchens. Use this wherever a meal is looked
/// up by id (the planner and its totals, the shopping list, meal detail,
/// favorites, history), because a saved plan may hold a dish from any
/// kitchen. Do not use it to build a pool to browse or generate from: that
/// choice belongs to the screen.
final allMealsProvider = FutureProvider<List<Meal>>((ref) async {
  final egyptian = await ref.watch(mealsProvider.future);
  final world = await ref.watch(worldMealsProvider.future);
  return [...egyptian, ...world];
});

final mealByIdProvider = Provider.family<Meal?, String>((ref, id) {
  final meals = ref.watch(allMealsProvider).asData?.value ?? const [];
  for (final meal in meals) {
    if (meal.id == id) return meal;
  }
  return null;
});

/// The dishes a search or a finder should look through.
///
/// [kitchen] is the `kitchen` value a screen was opened with: null for the
/// Egyptian catalogue, which is every screen's default and is why none of
/// them changes unless it is sent here on purpose; `all` for every kitchen;
/// otherwise a [Cuisine] name such as `italian`.
final mealPoolProvider = Provider.family<List<Meal>, String?>((ref, kitchen) {
  final egyptian = ref.watch(mealsProvider).valueOrNull ?? const <Meal>[];
  if (kitchen == null) return egyptian;
  final all = ref.watch(allMealsProvider).valueOrNull ?? egyptian;
  if (kitchen == 'all') return all;
  return mealsForCuisine(all, cuisineFromId(kitchen));
});

/// Dishes from one kitchen, or the whole Egyptian catalogue for
/// [Cuisine.egyptian]. A cuisine with no dishes yields an empty list.
List<Meal> mealsForCuisine(List<Meal> all, Cuisine cuisine) => [
      for (final meal in all)
        if (meal.cuisine == cuisine) meal
    ];
