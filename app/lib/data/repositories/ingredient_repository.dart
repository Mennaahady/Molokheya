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
    final ingredients = snapshot.docs.map((doc) => doc.data()).toList();
    _cache = ingredients;
    return ingredients;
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
