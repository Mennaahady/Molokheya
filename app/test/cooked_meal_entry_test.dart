import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/cooked_meal_entry.dart';

void main() {
  test('round-trips through JSON with a rating', () {
    final entry = CookedMealEntry(
      id: 'entry1',
      mealId: 'meal1',
      cookedAt: DateTime.utc(2026, 3, 5, 12, 30),
      rating: 4,
    );

    final json = entry.toJson();
    expect(json['meal_id'], 'meal1');
    expect(json['cooked_at'], '2026-03-05T12:30:00.000Z');
    expect(json['rating'], 4);

    final roundTripped = CookedMealEntry.fromJson('entry1', json);
    expect(roundTripped.id, entry.id);
    expect(roundTripped.mealId, entry.mealId);
    expect(roundTripped.cookedAt, entry.cookedAt);
    expect(roundTripped.rating, entry.rating);
  });

  test('omits the rating key from JSON when null', () {
    final entry = CookedMealEntry(id: 'entry1', mealId: 'meal1', cookedAt: DateTime.utc(2026, 3, 5));
    final json = entry.toJson();
    expect(json.containsKey('rating'), isFalse);
  });

  test('a doc with no rating key round-trips to a null rating', () {
    final entry = CookedMealEntry.fromJson('entry1', {
      'meal_id': 'meal1',
      'cooked_at': '2026-03-05T00:00:00.000Z',
    });
    expect(entry.rating, isNull);
  });
}
