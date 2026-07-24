import 'package:cloud_firestore/cloud_firestore.dart';

/// A single shopping list line, always scoped to one source meal (or none,
/// for a manually-added item). Unlike the old cross-meal-aggregated model,
/// the same ingredient needed by two different meals now produces two
/// separate lines — one per meal — so each meal's ingredient list stays
/// intact and independently scalable by [mealServings].
///
/// [id] is `'<mealId>::<ingredientId>::<unit>'` for plan-derived items (a
/// stable key regeneration can use to preserve [purchased] and
/// [mealServings]), or a synthetic `'custom:<timestamp>'` for manually added
/// items, which regeneration never touches.
class ShoppingListItem {
  final String id;
  final String? ingredientId;
  final String nameAr;
  final String nameEn;
  final num quantity;
  final String unit;
  final bool purchased;
  final bool isCustom;

  /// Null for custom items. Non-null for plan-derived items, identifying
  /// which meal this line came from.
  final String? mealId;
  final String? mealNameAr;
  final String? mealNameEn;

  /// The serving count [quantity] is currently scaled to for this meal.
  /// Adjustable independently per meal via the shopping list's portion
  /// stepper; defaults to the meal's own `servingsDefault` when first
  /// generated.
  final num? mealServings;

  const ShoppingListItem({
    required this.id,
    required this.ingredientId,
    required this.nameAr,
    required this.nameEn,
    required this.quantity,
    required this.unit,
    required this.purchased,
    required this.isCustom,
    this.mealId,
    this.mealNameAr,
    this.mealNameEn,
    this.mealServings,
  });

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;

  String? mealName(String languageCode) =>
      mealId == null ? null : (languageCode == 'ar' ? mealNameAr : mealNameEn);

  ShoppingListItem copyWith({num? quantity, bool? purchased, num? mealServings}) => ShoppingListItem(
        id: id,
        ingredientId: ingredientId,
        nameAr: nameAr,
        nameEn: nameEn,
        quantity: quantity ?? this.quantity,
        unit: unit,
        purchased: purchased ?? this.purchased,
        isCustom: isCustom,
        mealId: mealId,
        mealNameAr: mealNameAr,
        mealNameEn: mealNameEn,
        mealServings: mealServings ?? this.mealServings,
      );

  factory ShoppingListItem.fromJson(Map<String, dynamic> json) => ShoppingListItem(
        id: json['id'] as String,
        ingredientId: json['ingredient_id'] as String?,
        nameAr: json['name_ar'] as String,
        nameEn: json['name_en'] as String,
        quantity: json['quantity'] as num,
        unit: json['unit'] as String,
        purchased: json['purchased'] as bool? ?? false,
        isCustom: json['is_custom'] as bool? ?? false,
        mealId: json['meal_id'] as String?,
        mealNameAr: json['meal_name_ar'] as String?,
        mealNameEn: json['meal_name_en'] as String?,
        mealServings: json['meal_servings'] as num?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ingredient_id': ingredientId,
        'name_ar': nameAr,
        'name_en': nameEn,
        'quantity': quantity,
        'unit': unit,
        'purchased': purchased,
        'is_custom': isCustom,
        'meal_id': mealId,
        'meal_name_ar': mealNameAr,
        'meal_name_en': mealNameEn,
        'meal_servings': mealServings,
      };
}

class ShoppingList {
  final List<ShoppingListItem> items;

  const ShoppingList({required this.items});

  factory ShoppingList.empty() => const ShoppingList(items: []);

  factory ShoppingList.fromJson(Map<String, dynamic>? json) {
    if (json == null) return ShoppingList.empty();
    final raw = (json['items'] as List<dynamic>? ?? const []);
    return ShoppingList(
      items: raw.map((e) => ShoppingListItem.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
    );
  }

  Map<String, dynamic> toJson() => {'items': items.map((i) => i.toJson()).toList()};

  static ShoppingList fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      ShoppingList.fromJson(snapshot.data());

  static Map<String, dynamic> toFirestore(ShoppingList list, SetOptions? options) =>
      list.toJson();
}
