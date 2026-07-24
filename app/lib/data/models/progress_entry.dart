import 'package:cloud_firestore/cloud_firestore.dart';

/// A single point-in-time measurement the user logs themselves — distinct
/// from [NutritionProfile.currentWeightKg], which is the profile's *latest*
/// snapshot. Logging a new entry updates that current-profile field too
/// (see NutritionProfileRepository usage in the progress-save flow), but
/// this collection is never overwritten — it's the historical record
/// ("starting weight", "recent entries") that the current profile alone
/// can't reconstruct once it's been edited forward.
///
/// [waistCm], [bodyFatPercentage] and [note] are all genuinely optional —
/// a user logging just their weight is the common case, not a partial one.
class ProgressEntry {
  final String id;
  final DateTime date;
  final double weightKg;
  final double? waistCm;
  final double? bodyFatPercentage;
  final String? note;

  const ProgressEntry({
    required this.id,
    required this.date,
    required this.weightKg,
    this.waistCm,
    this.bodyFatPercentage,
    this.note,
  });

  factory ProgressEntry.fromJson(String id, Map<String, dynamic> json) => ProgressEntry(
        id: id,
        date: DateTime.parse(json['date'] as String),
        weightKg: (json['weight_kg'] as num).toDouble(),
        waistCm: (json['waist_cm'] as num?)?.toDouble(),
        bodyFatPercentage: (json['body_fat_percentage'] as num?)?.toDouble(),
        note: json['note'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'weight_kg': weightKg,
        'waist_cm': waistCm,
        'body_fat_percentage': bodyFatPercentage,
        'note': note,
      };

  static ProgressEntry fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      ProgressEntry.fromJson(snapshot.id, snapshot.data()!);

  static Map<String, dynamic> toFirestore(ProgressEntry entry, SetOptions? options) => entry.toJson();
}
