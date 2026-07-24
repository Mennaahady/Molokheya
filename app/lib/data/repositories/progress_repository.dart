import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/progress_entry.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';
import 'plan_repository.dart';

/// Local to the signed-in account, same scoping as every other per-user
/// collection in this app.
class ProgressRepository {
  final FirestoreService _firestore;

  ProgressRepository(this._firestore);

  /// Chronological (oldest first) — every "starting weight" / "change since
  /// last entry" calculation reads this order directly rather than
  /// re-sorting.
  Stream<List<ProgressEntry>> watchAll(String uid) => _firestore
      .progressEntries(uid)
      .orderBy('date')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  Future<void> add(String uid, ProgressEntry entry) =>
      _firestore.progressEntries(uid).doc(entry.id).set(entry);
}

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(firestoreServiceProvider)),
);

final progressEntriesProvider = StreamProvider<List<ProgressEntry>>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(progressRepositoryProvider).watchAll(uid);
});
