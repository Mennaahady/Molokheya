import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ingredient.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';

class IngredientRepository {
  final FirestoreService _firestore;
  List<Ingredient>? _cache;

  IngredientRepository(this._firestore);

  Future<List<Ingredient>> fetchAll() async {
    final cached = _cache;
    if (cached != null) return cached;
    final snapshot = await _firestore.ingredients.get();
    final egyptian = snapshot.docs.map((doc) => doc.data()).toList();
    final world = await _fetchWorld();
    // One list for both catalogues, so cost, nutrition, allergens and the
    // shopping list resolve an ingredient the same way wherever it came
    // from. A world id never reuses an Egyptian id (the data gate checks),
    // but if one did, the Egyptian record wins.
    final known = {for (final i in egyptian) i.id};
    final ingredients = [...egyptian, for (final i in world ?? const <Ingredient>[]) if (!known.contains(i.id)) i];
    // A failed world read is not remembered, so the next call tries again
    // instead of leaving every world dish with a partial cost all session.
    if (world != null) _cache = ingredients;
    return ingredients;
  }

  /// The ingredients only the International Kitchens use. Optional: null
  /// means the collection could not be read, which is never an error.
  Future<List<Ingredient>?> _fetchWorld() async {
    try {
      final snapshot = await _firestore.worldIngredients.get();
      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (_) {
      return null;
    }
  }

  Future<List<Ingredient>> search(String query, String languageCode) async {
    final all = await fetchAll();
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return const [];
    return all
        .where((i) => i.name(languageCode).toLowerCase().contains(normalized))
        .toList(growable: false);
  }
}

final ingredientRepositoryProvider = Provider<IngredientRepository>(
  (ref) => IngredientRepository(ref.watch(firestoreServiceProvider)),
);

final ingredientsProvider = FutureProvider<List<Ingredient>>(
  (ref) => ref.watch(ingredientRepositoryProvider).fetchAll(),
);

final ingredientByIdProvider = Provider.family<Ingredient?, String>((ref, id) {
  final ingredients = ref.watch(ingredientsProvider).asData?.value ?? const [];
  for (final ingredient in ingredients) {
    if (ingredient.id == id) return ingredient;
  }
  return null;
});
