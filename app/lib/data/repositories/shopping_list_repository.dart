import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ingredient.dart';
import '../models/meal.dart';
import '../models/shopping_list_item.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart';

/// Pure, Firestore-free aggregation: one line per (meal, ingredient, unit) —
/// deliberately *not* summed across meals, so each meal's ingredient list
/// stays intact and independently scalable by its own serving count. A meal
/// planned more than once in the week still only produces one shopping
/// section (the first occurrence wins), matching how `plannedMeals` is
/// built from deduplicated catalog meals upstream.
///
/// `purchased` and any previously-adjusted `mealServings` are carried over
/// from [previousItems] when the same (mealId, ingredientId, unit) is still
/// present; manually-added custom items in [previousItems] pass through
/// untouched.
List<ShoppingListItem> aggregateShoppingList({
  required List<Meal> plannedMeals,
  required Map<String, Ingredient> ingredientsById,
  required List<ShoppingListItem> previousItems,
}) {
  final previousByKey = <String, ShoppingListItem>{
    for (final item in previousItems)
      if (!item.isCustom && item.mealId != null) '${item.mealId}::${item.ingredientId}::${item.unit}': item,
  };
  final previousServingsByMealId = <String, num>{
    for (final item in previousItems)
      if (!item.isCustom && item.mealId != null && item.mealServings != null)
        item.mealId!: item.mealServings!,
  };

  final generated = <ShoppingListItem>[];
  final seenMealIds = <String>{};
  for (final meal in plannedMeals) {
    if (!seenMealIds.add(meal.id)) continue;
    final servings = previousServingsByMealId[meal.id] ?? meal.servingsDefault;
    for (final ref in meal.ingredients) {
      final ingredient = ingredientsById[ref.ingredientId];
      final key = '${meal.id}::${ref.ingredientId}::${ref.unit}';
      generated.add(ShoppingListItem(
        id: key,
        ingredientId: ref.ingredientId,
        nameAr: ingredient?.nameAr ?? ref.ingredientId,
        nameEn: ingredient?.nameEn ?? ref.ingredientId,
        quantity: ref.quantity / meal.servingsDefault * servings,
        unit: ref.unit,
        purchased: previousByKey[key]?.purchased ?? false,
        isCustom: false,
        mealId: meal.id,
        mealNameAr: meal.nameAr,
        mealNameEn: meal.nameEn,
        mealServings: servings,
      ));
    }
  }

  final customItems = previousItems.where((item) => item.isCustom).toList();

  return [...generated, ...customItems];
}

class ShoppingListRepository {
  final FirestoreService _firestore;

  ShoppingListRepository(this._firestore);

  Stream<ShoppingList> watch(String uid) => _firestore
      .shoppingListDoc(uid)
      .snapshots()
      .map((snapshot) => snapshot.data() ?? ShoppingList.empty());

  Future<void> _save(String uid, List<ShoppingListItem> items) =>
      _firestore.shoppingListDoc(uid).set(ShoppingList(items: items));

  Future<void> regenerateFromPlan({
    required String uid,
    required List<Meal> plannedMeals,
    required Map<String, Ingredient> ingredientsById,
    required List<ShoppingListItem> previousItems,
  }) {
    final items = aggregateShoppingList(
      plannedMeals: plannedMeals,
      ingredientsById: ingredientsById,
      previousItems: previousItems,
    );
    return _save(uid, items);
  }

  Future<void> setPurchased(
    String uid,
    List<ShoppingListItem> currentItems,
    String itemId,
    bool purchased,
  ) {
    final updated = currentItems
        .map((item) => item.id == itemId ? item.copyWith(purchased: purchased) : item)
        .toList();
    return _save(uid, updated);
  }

  /// Rescales every line belonging to [mealId] to [newServings], relative to
  /// each line's own currently-stored servings — so adjusting one meal's
  /// portion never touches another meal's ingredients.
  Future<void> setMealServings(
    String uid,
    List<ShoppingListItem> currentItems,
    String mealId,
    num newServings,
  ) {
    final updated = currentItems.map((item) {
      if (item.mealId != mealId || item.mealServings == null) return item;
      final scaled = item.quantity * newServings / item.mealServings!;
      return item.copyWith(quantity: scaled, mealServings: newServings);
    }).toList();
    return _save(uid, updated);
  }

  Future<void> addCustomItem(
    String uid,
    List<ShoppingListItem> currentItems,
    String name,
  ) {
    final item = ShoppingListItem(
      id: 'custom:${DateTime.now().microsecondsSinceEpoch}',
      ingredientId: null,
      nameAr: name,
      nameEn: name,
      quantity: 1,
      unit: '',
      purchased: false,
      isCustom: true,
    );
    return _save(uid, [...currentItems, item]);
  }

  Future<void> removeItem(
    String uid,
    List<ShoppingListItem> currentItems,
    String itemId,
  ) {
    final updated = currentItems.where((item) => item.id != itemId).toList();
    return _save(uid, updated);
  }

  /// One write for a whole combined line (see [combineShoppingListItems]),
  /// rather than one per underlying meal line.
  Future<void> setPurchasedForIds(
    String uid,
    List<ShoppingListItem> currentItems,
    Set<String> itemIds,
    bool purchased,
  ) {
    final updated = currentItems
        .map((item) => itemIds.contains(item.id) ? item.copyWith(purchased: purchased) : item)
        .toList();
    return _save(uid, updated);
  }

  Future<void> removeItems(
    String uid,
    List<ShoppingListItem> currentItems,
    Set<String> itemIds,
  ) {
    final updated = currentItems.where((item) => !itemIds.contains(item.id)).toList();
    return _save(uid, updated);
  }
}

/// One shopping line summed across every meal that uses the ingredient in
/// that unit. A *view* over the stored items, never stored itself: the
/// per-meal lines stay the source of truth so each meal keeps its own
/// serving count and the per-meal view keeps working unchanged.
///
/// The ask, from a tester on 2026-09-23: "I have dried coriander under one
/// meal and dried coriander under another; as someone holding a shopping
/// list I need to know the total for the week."
class CombinedShoppingLine {
  final String key;
  final String? ingredientId;
  final String nameAr;
  final String nameEn;
  final num quantity;
  final String unit;

  /// The per-meal lines this sums, in first-appearance order.
  final List<ShoppingListItem> sources;

  const CombinedShoppingLine({
    required this.key,
    required this.ingredientId,
    required this.nameAr,
    required this.nameEn,
    required this.quantity,
    required this.unit,
    required this.sources,
  });

  /// Bought only when every meal's share is bought, so ticking it in one
  /// view and untick in the other agree.
  bool get purchased => sources.every((s) => s.purchased);

  int get mealCount => sources.map((s) => s.mealId).toSet().length;

  Set<String> get sourceIds => sources.map((s) => s.id).toSet();

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;
}

/// Groups plan-derived items by ingredient and unit, summing quantities.
/// Custom items are left out; they have no ingredient to merge on and the
/// screen lists them separately in both views. Different units of the same
/// ingredient stay separate lines rather than being converted: "2 cups"
/// plus "3 tbsp" as one number would be a guess dressed up as a total.
List<CombinedShoppingLine> combineShoppingListItems(List<ShoppingListItem> items) {
  final byKey = <String, List<ShoppingListItem>>{};
  final order = <String>[];
  for (final item in items) {
    if (item.isCustom || item.mealId == null) continue;
    final key = '${item.ingredientId ?? item.nameEn}::${item.unit}';
    final bucket = byKey.putIfAbsent(key, () {
      order.add(key);
      return [];
    });
    bucket.add(item);
  }
  return [
    for (final key in order)
      CombinedShoppingLine(
        key: key,
        ingredientId: byKey[key]!.first.ingredientId,
        nameAr: byKey[key]!.first.nameAr,
        nameEn: byKey[key]!.first.nameEn,
        quantity: byKey[key]!.fold<num>(0, (sum, s) => sum + s.quantity),
        unit: byKey[key]!.first.unit,
        sources: List.unmodifiable(byKey[key]!),
      ),
  ];
}

final shoppingListRepositoryProvider = Provider<ShoppingListRepository>(
  (ref) => ShoppingListRepository(ref.watch(firestoreServiceProvider)),
);

final shoppingListProvider = StreamProvider<ShoppingList>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(shoppingListRepositoryProvider).watch(uid);
});
