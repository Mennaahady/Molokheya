import 'package:cloud_firestore/cloud_firestore.dart';

/// One "I cooked this" log entry — a real multi-doc collection (like
/// [ProgressEntry], not a singleton blob like favorites) since a user can
/// cook the same meal many times on different dates, each with its own
/// rating. [rating] starts null (logging a cook doesn't require rating it
/// immediately) and can be set or changed afterward from the meal-detail
/// screen or History. [photoPath] is optional for the same reason: the cook
/// is logged first and the photo, if there is one, lands afterwards.
class CookedMealEntry {
  final String id;
  final String mealId;
  final DateTime cookedAt;
  final int? rating;

  /// Storage object path, not a download URL: `users/{uid}/cooked/{id}.jpg`.
  ///
  /// A path rather than a URL on purpose. A Firebase download URL carries a
  /// token that grants read to anyone holding the link, which quietly turns a
  /// private photo into a shareable one the moment the string escapes; a path
  /// is meaningless without an authenticated read, so the photo stays as
  /// private as the document pointing at it. It is also derivable from the
  /// entry id, which is what makes cleanup on delete possible.
  final String? photoPath;

  const CookedMealEntry({
    required this.id,
    required this.mealId,
    required this.cookedAt,
    this.rating,
    this.photoPath,
  });

  bool get hasPhoto => photoPath != null;

  /// The object path this entry's photo must live at. The Storage and
  /// Firestore rules both enforce exactly this shape, so it is defined once
  /// here and derived everywhere else rather than assembled by each caller.
  static String photoPathFor(String uid, String entryId) => 'users/$uid/cooked/$entryId.jpg';

  CookedMealEntry copyWith({int? rating, String? photoPath}) => CookedMealEntry(
        id: id,
        mealId: mealId,
        cookedAt: cookedAt,
        rating: rating ?? this.rating,
        photoPath: photoPath ?? this.photoPath,
      );

  factory CookedMealEntry.fromJson(String id, Map<String, dynamic> json) => CookedMealEntry(
        id: id,
        mealId: json['meal_id'] as String,
        cookedAt: DateTime.parse(json['cooked_at'] as String),
        rating: json['rating'] as int?,
        photoPath: json['photo_path'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'meal_id': mealId,
        'cooked_at': cookedAt.toIso8601String(),
        if (rating != null) 'rating': rating,
        if (photoPath != null) 'photo_path': photoPath,
      };

  static CookedMealEntry fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      CookedMealEntry.fromJson(snapshot.id, snapshot.data()!);

  static Map<String, dynamic> toFirestore(CookedMealEntry entry, SetOptions? options) => entry.toJson();
}
