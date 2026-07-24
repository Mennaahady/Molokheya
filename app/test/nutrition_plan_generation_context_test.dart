import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/nutrition_plan_generation_context.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';

NutritionProfile _profile({Map<String, bool> allergies = const {}}) => NutritionProfile(
      age: 30,
      heightCm: 175,
      currentWeightKg: 75,
      sex: BiologicalSex.male,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: NutritionGoal.maintain,
      targetsAreManual: true,
      targets: const NutritionTargets(calories: 2000, proteinGrams: 100, carbsGrams: 250, fatGrams: 65, fiberGrams: 30),
      dietaryPreferences: DietaryPreferences(allergiesAndIntolerances: allergies),
      mealSlotShare: const {},
      lastUpdated: DateTime(2026, 1, 1),
    );

void main() {
  group('NutritionPlanGenerationContext', () {
    test('two contexts from an identical profile are equal', () {
      final profile = _profile();
      expect(
        NutritionPlanGenerationContext.fromProfile(profile),
        NutritionPlanGenerationContext.fromProfile(profile),
      );
    });

    test('matches() is true for the profile it was built from', () {
      final profile = _profile();
      final context = NutritionPlanGenerationContext.fromProfile(profile);
      expect(context.matches(profile), isTrue);
    });

    test('matches() is false once the profile changes', () {
      final original = _profile();
      final context = NutritionPlanGenerationContext.fromProfile(original);
      final updated = _profile(allergies: {AllergyOrIntolerance.eggAllergy.name: true});
      expect(context.matches(updated), isFalse);
    });

    test('survives a JSON round-trip', () {
      final context = NutritionPlanGenerationContext.fromProfile(
        _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true}),
      );
      final restored = NutritionPlanGenerationContext.fromJson(context.toJson());
      expect(restored, context);
    });
  });
}
