// Temporary preview tool — renders each featured-meal illustration to a PNG
// so it can be visually checked without running the full app. Not a real
// test; run explicitly: flutter test test/tool_preview_illustrations.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/widgets/dish_illustration.dart';

const _meals = [
  ('koshari', MealCategory.mainDish),
  ('molokhia_chicken', MealCategory.mainDish),
  ('ful_medames', MealCategory.breakfast),
  ('sayadeya', MealCategory.mainDish),
  ('taameya', MealCategory.breakfast),
  ('hawawshi', MealCategory.mainDish),
  ('salata_baladi', MealCategory.side),
  ('shorbet_ads', MealCategory.soupStew),
  ('om_ali', MealCategory.dessert),
  ('basbousa', MealCategory.dessert),
];

void main() {
  test('render illustration previews', () async {
    for (final (id, category) in _meals) {
      final bytes = await renderDishIllustrationPng(mealId: id, category: category, size: 168);
      final file = File('preview_$id.png');
      await file.writeAsBytes(bytes);
      // ignore: avoid_print
      print('Wrote ${file.path}');
    }
  });
}
