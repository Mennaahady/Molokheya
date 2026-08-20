import 'package:cloud_firestore/cloud_firestore.dart';

/// One "I cooked this" log entry — a real multi-doc collection (like
/// [ProgressEntry], not a singleton blob like favorites) since a user can
/// cook the same meal many times on different dates, each with its own
/// rating. [rating] starts null (logging a cook doesn't require rating it
/// immediately) and can be set or changed afterward from the meal-detail
/// screen or History.
class CookedMealEntry {
  final String id;
  final String mealId;
  final DateTime cookedAt;
  final int? rating;

  const CookedMealEntry({
    required this.id,
    required this.mealId,
    required this.cookedAt,
    this.rating,
  });

  factory CookedMealEntry.fromJson(String id, Map<String, dynamic> json) => CookedMealEntry(
        id: id,
        mealId: json['meal_id'] as String,
        cookedAt: DateTime.parse(json['cooked_at'] as String),
        rating: json['rating'] as int?,
      );

  Map<String, dynamic> toJson() => {
        'meal_id': mealId,
        'cooked_at': cookedAt.toIso8601String(),
        if (rating != null) 'rating': rating,
      };

  static CookedMealEntry fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      CookedMealEntry.fromJson(snapshot.id, snapshot.data()!);

  static Map<String, dynamic> toFirestore(CookedMealEntry entry, SetOptions? options) => entry.toJson();
}
