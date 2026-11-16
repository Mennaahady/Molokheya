import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal.dart';

/// A copy of the recipe catalogue kept on the phone, used only when the live
/// read fails (offline, or asked before sign-in finished). It is never read
/// first, so a stale copy cannot hide a fresher catalogue: the live read always
/// wins, and each successful read replaces the copy.
///
/// Every method swallows its own errors. A broken cache must never break the app.
class CatalogCache {
  static const _prefix = 'catalog_cache_v1_';

  final Future<SharedPreferences> Function() _prefs;
  CatalogCache({Future<SharedPreferences> Function()? prefs}) : _prefs = prefs ?? SharedPreferences.getInstance;

  Future<void> save(String name, List<Meal> meals) async {
    if (meals.isEmpty) return;
    try {
      final prefs = await _prefs();
      final body = jsonEncode({
        'meals': {for (final meal in meals) meal.id: meal.toJson()},
      });
      await prefs.setString('$_prefix$name', body);
    } catch (error) {
      debugPrint('catalog cache save failed ($name): $error');
    }
  }

  /// The saved meals, or null when there is no usable copy.
  Future<List<Meal>?> load(String name) async {
    try {
      final prefs = await _prefs();
      final raw = prefs.getString('$_prefix$name');
      if (raw == null) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final entries = Map<String, dynamic>.from(decoded['meals'] as Map);
      final meals = [
        for (final entry in entries.entries) Meal.fromJson(entry.key, Map<String, dynamic>.from(entry.value as Map)),
      ];
      return meals.isEmpty ? null : meals;
    } catch (error) {
      debugPrint('catalog cache load failed ($name): $error');
      return null;
    }
  }
}
