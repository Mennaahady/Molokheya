import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/repositories/catalog_cache.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/services/firestore_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Meal> _seed(String path) {
  final raw = jsonDecode(File(path).readAsStringSync()) as List<dynamic>;
  return [for (final r in raw) Meal.fromJson((r as Map<String, dynamic>)['id'] as String, r)];
}

/// A Firestore that is down: every read throws, as it does before sign-in
/// finishes or without a connection.
class _DownFirestore implements FirestoreService {
  @override
  CollectionReference<Meal> get meals => throw StateError('offline');
  @override
  CollectionReference<Meal> get worldMeals => throw StateError('offline');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the real catalogue survives a save and a load unchanged', () async {
    final meals = [..._seed('../seed/seed_data/meals.json'), ..._seed('../seed/world_seed_data/world_meals.json')];
    expect(meals.length, greaterThan(100));
    final cache = CatalogCache();
    await cache.save('all', meals);
    final back = await cache.load('all');
    expect(back, isNotNull);
    expect(back!.length, meals.length);
    final byId = {for (final m in back) m.id: m};
    for (final meal in meals) {
      expect(jsonEncode(byId[meal.id]!.toJson()), jsonEncode(meal.toJson()), reason: meal.id);
    }
  });

  test('nothing is kept for an empty list, and a missing or broken copy loads as null', () async {
    final cache = CatalogCache();
    await cache.save('world', const []);
    expect(await cache.load('world'), isNull);
    SharedPreferences.setMockInitialValues({'catalog_cache_v1_world': 'not json'});
    expect(await CatalogCache().load('world'), isNull);
  });

  test('a failed live read falls back to the last good copy, for both catalogues', () async {
    final cache = CatalogCache();
    await cache.save('meals', _seed('../seed/seed_data/meals.json'));
    await cache.save('world', _seed('../seed/world_seed_data/world_meals.json'));
    final repository = MealRepository(_DownFirestore(), saved: cache);
    expect((await repository.fetchAll()).length, 117);
    expect((await repository.fetchWorld()).length, 40);
  });

  test('with no copy, the Egyptian read still fails loudly and the world read stays empty', () async {
    final repository = MealRepository(_DownFirestore(), saved: CatalogCache());
    await expectLater(repository.fetchAll(), throwsStateError);
    expect(await repository.fetchWorld(), isEmpty);
  });
}
