import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/store_type.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';

class StoreTypeRepository {
  final FirestoreService _firestore;
  List<StoreType>? _cache;

  StoreTypeRepository(this._firestore);

  Future<List<StoreType>> fetchAll() async {
    final cached = _cache;
    if (cached != null) return cached;
    final snapshot = await _firestore.storeTypes.get();
    final storeTypes = snapshot.docs.map((doc) => doc.data()).toList();
    _cache = storeTypes;
    return storeTypes;
  }
}

final storeTypeRepositoryProvider = Provider<StoreTypeRepository>(
  (ref) => StoreTypeRepository(ref.watch(firestoreServiceProvider)),
);

final storeTypesProvider = FutureProvider<List<StoreType>>(
  (ref) => ref.watch(storeTypeRepositoryProvider).fetchAll(),
);

/// Resolves a list of store type ids to their StoreType objects, in
/// whatever order the catalog returned them, dropping unknown ids.
final storeTypesByIdsProvider = Provider.family<List<StoreType>, List<String>>((ref, ids) {
  final all = ref.watch(storeTypesProvider).asData?.value ?? const [];
  return all.where((s) => ids.contains(s.id)).toList(growable: false);
});
