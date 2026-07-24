import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

class StoreType {
  final String id;
  final String nameAr;
  final String nameEn;
  final StoreCategory category;
  final String notesAr;
  final String notesEn;

  const StoreType({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.notesAr,
    required this.notesEn,
  });

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;
  String notes(String languageCode) => languageCode == 'ar' ? notesAr : notesEn;

  factory StoreType.fromJson(String id, Map<String, dynamic> json) => StoreType(
        id: id,
        nameAr: json['name_ar'] as String,
        nameEn: json['name_en'] as String,
        category: storeCategoryFromId(json['category'] as String),
        notesAr: json['notes_ar'] as String? ?? '',
        notesEn: json['notes_en'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'name_ar': nameAr,
        'name_en': nameEn,
        'category': category.name,
        'notes_ar': notesAr,
        'notes_en': notesEn,
      };

  static StoreType fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      StoreType.fromJson(snapshot.id, snapshot.data()!);

  static Map<String, dynamic> toFirestore(StoreType storeType, SetOptions? options) =>
      storeType.toJson();
}
