import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/images/cooked_photo_processor.dart';
import '../models/cooked_meal_entry.dart';
import '../services/cooked_photo_storage.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart';

/// Local to the signed-in account, same scoping as every other per-user
/// collection in this app.
class CookedMealRepository {
  final FirestoreService _firestore;
  final CookedPhotoStorage _photos;

  CookedMealRepository(this._firestore, this._photos);

  /// Most-recently-cooked first — the natural order for a History screen.
  Stream<List<CookedMealEntry>> watchAll(String uid) => _firestore
      .cookedMeals(uid)
      .orderBy('cooked_at', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  /// Logs a new "cooked" entry (unrated) and returns it so the caller has
  /// the generated id on hand to immediately offer a rating.
  Future<CookedMealEntry> logCooked(String uid, String mealId) async {
    final entry = CookedMealEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      mealId: mealId,
      cookedAt: DateTime.now(),
    );
    await _firestore.cookedMeals(uid).doc(entry.id).set(entry);
    return entry;
  }

  /// Logs a portion the person ate ("I had one and a half servings of this"),
  /// as opposed to [logCooked], which records only that it was made. Only
  /// entries made here count towards the day's eaten total.
  Future<CookedMealEntry> logEaten(String uid, String mealId, double servings, {DateTime? at}) async {
    final when = at ?? DateTime.now();
    final entry = CookedMealEntry(
      id: when.microsecondsSinceEpoch.toString(),
      mealId: mealId,
      cookedAt: when,
      servings: servings,
    );
    await _firestore.cookedMeals(uid).doc(entry.id).set(entry);
    return entry;
  }

  Future<void> setRating(String uid, String entryId, int rating) =>
      _firestore.cookedMeals(uid).doc(entryId).update({'rating': rating});

  /// Processes a camera or gallery original and attaches it to an entry that
  /// has already been logged.
  ///
  /// Every step can fail (a photo that won't decode, a dead connection on the
  /// upload, a rule rejection) and none of them touch the entry until the
  /// bytes are actually in the bucket. That ordering is the whole point: the
  /// cook is logged the moment the button is pressed, and a photo that never
  /// arrives costs the user nothing but the photo.
  ///
  /// Returns the stored object path.
  Future<String> attachPhoto(String uid, String entryId, Uint8List original) async {
    final processed = await processCookedPhoto(original);
    if (processed.lengthInBytes >= CookedPhotoProcessor.maxUploadBytes) {
      // Practically unreachable at 1280px and the bottom of the quality
      // ladder, but the Storage rule would reject it with an opaque
      // permission error, and a clear failure beats a confusing one.
      throw const PhotoTooLargeException();
    }
    final path = await _photos.upload(uid, entryId, processed);
    await _firestore.cookedMeals(uid).doc(entryId).update({'photo_path': path});
    return path;
  }

  /// Removes an entry and its photo together.
  ///
  /// Photo first, deliberately. If the document went first and the object
  /// delete then failed, the result would be a file in the bucket that
  /// nothing points at: invisible to the user, impossible to attribute, and
  /// still billed. The other order fails safe, because a document whose
  /// photo is already gone just renders without one.
  Future<void> deleteEntry(String uid, CookedMealEntry entry) async {
    final path = entry.photoPath;
    if (path != null) await _photos.delete(path);
    await _firestore.cookedMeals(uid).doc(entry.id).delete();
  }
}

/// Raised when a processed photo is still over what the Storage rule accepts.
class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();

  @override
  String toString() => 'PhotoTooLargeException: the processed photo is still over the upload cap';
}

final cookedMealRepositoryProvider = Provider<CookedMealRepository>(
  (ref) => CookedMealRepository(
    ref.watch(firestoreServiceProvider),
    ref.watch(cookedPhotoStorageProvider),
  ),
);

final cookedMealsProvider = StreamProvider<List<CookedMealEntry>>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(cookedMealRepositoryProvider).watchAll(uid);
});
