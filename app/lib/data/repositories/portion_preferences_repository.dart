import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart' show currentUidProvider;

/// How many portions a recipe is shown at, which is a property of the cook
/// and not of the recipe.
///
/// The app used to open every recipe at its own batch size, usually four,
/// on the reasoning that the ingredient list then reads exactly as written
/// with no fractions. That is true and it is still the wrong default: most
/// people are not cooking for the number the recipe happens to assume, and
/// a list they have to mentally divide is worse than one with a ¼ in it.
///
/// [defaultServings] is the household size, used for any recipe with no
/// specific answer. [perMeal] overrides it for individual recipes, for the
/// dish you always make a big batch of.
class PortionPreferences {
  final int defaultServings;
  final Map<String, int> perMeal;

  const PortionPreferences({this.defaultServings = 1, this.perMeal = const {}});

  /// Portions to open [mealId] at: its own override, else the household
  /// size. Never the recipe's batch size, which is what this replaces.
  int forMeal(String mealId) => perMeal[mealId] ?? defaultServings;

  factory PortionPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PortionPreferences();
    final raw = json['per_meal'] as Map<String, dynamic>? ?? const {};
    return PortionPreferences(
      defaultServings: (json['default_servings'] as num?)?.toInt() ?? 1,
      perMeal: {
        for (final entry in raw.entries)
          if (entry.value is num) entry.key: (entry.value as num).toInt(),
      },
    );
  }
}

class PortionPreferencesRepository {
  final FirestoreService _firestore;

  PortionPreferencesRepository(this._firestore);

  Stream<PortionPreferences> watch(String uid) => _firestore
      .portionPreferencesDoc(uid)
      .snapshots()
      .map((snapshot) => PortionPreferences.fromJson(snapshot.data()));

  /// "Save for all meals": the household size.
  ///
  /// Clears every per-meal override, because the alternative is silent and
  /// confusing: someone who sets four for everything and still sees two on
  /// a recipe they adjusted weeks ago has no way to tell why.
  Future<void> setDefault(String uid, int servings) =>
      _firestore.portionPreferencesDoc(uid).set(
        {'default_servings': servings, 'per_meal': <String, dynamic>{}},
        SetOptions(merge: true),
      );

  /// "Save for this meal only".
  Future<void> setForMeal(String uid, String mealId, int servings) =>
      _firestore.portionPreferencesDoc(uid).set(
        {
          'per_meal': {mealId: servings},
        },
        SetOptions(merge: true),
      );
}

final portionPreferencesRepositoryProvider = Provider<PortionPreferencesRepository>(
  (ref) => PortionPreferencesRepository(ref.watch(firestoreServiceProvider)),
);

final portionPreferencesProvider = StreamProvider<PortionPreferences>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(portionPreferencesRepositoryProvider).watch(uid);
});
