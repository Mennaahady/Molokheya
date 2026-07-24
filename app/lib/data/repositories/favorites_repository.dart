import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart' show currentUidProvider;

/// A free feature — every account, subscribed or not, can favorite meals.
/// Uses Firestore's `arrayUnion`/`arrayRemove` so toggling never needs to
/// read the current list first (no race between two quick taps on
/// different devices/tabs overwriting each other).
class FavoritesRepository {
  final FirestoreService _firestore;

  FavoritesRepository(this._firestore);

  Stream<Set<String>> watch(String uid) => _firestore.favoritesDoc(uid).snapshots().map((snapshot) {
        final ids = snapshot.data()?['meal_ids'] as List<dynamic>? ?? const [];
        return ids.map((id) => id as String).toSet();
      });

  Future<void> setFavorite(String uid, String mealId, bool isFavorite) {
    final ref = _firestore.favoritesDoc(uid);
    return ref.set(
      {
        'meal_ids': isFavorite ? FieldValue.arrayUnion([mealId]) : FieldValue.arrayRemove([mealId]),
      },
      SetOptions(merge: true),
    );
  }
}

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FavoritesRepository(ref.watch(firestoreServiceProvider)),
);

final favoritesProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(favoritesRepositoryProvider).watch(uid);
});

final isMealFavoriteProvider = Provider.family<bool, String>((ref, mealId) {
  return ref.watch(favoritesProvider).valueOrNull?.contains(mealId) ?? false;
});
