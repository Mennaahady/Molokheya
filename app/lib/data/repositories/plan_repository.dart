import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weekly_plan.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'meal_repository.dart';

export '../services/auth_service.dart' show authServiceProvider, currentUserProvider, currentUidProvider;

class PlanRepository {
  final FirestoreService _firestore;

  PlanRepository(this._firestore);

  Stream<WeeklyPlan> watch(String uid) => _firestore
      .weeklyPlanDoc(uid)
      .snapshots()
      .map((snapshot) => snapshot.data() ?? WeeklyPlan.empty());

  Future<void> save(String uid, WeeklyPlan plan) =>
      _firestore.weeklyPlanDoc(uid).set(plan);
}

final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => PlanRepository(ref.watch(firestoreServiceProvider)),
);

final weeklyPlanProvider = StreamProvider<WeeklyPlan>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(planRepositoryProvider).watch(uid);
});
