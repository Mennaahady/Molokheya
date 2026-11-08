import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/nutrition_profile_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/features/assistant/assistant_client.dart';
import 'package:molokheya/features/assistant/assistant_consent.dart';
import 'package:molokheya/features/assistant/assistant_providers.dart';

class _GrantedConsentStore implements AssistantConsentStore {
  @override
  Future<bool> read(String uid) async => true;

  @override
  Future<void> write(String uid, bool granted) async {}
}

Meal _meal(String id, String en, Cuisine cuisine, double calories) => Meal(
      id: id,
      nameAr: en,
      nameEn: en,
      category: MealCategory.mainDish,
      cuisine: cuisine,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 1,
      steps: const [],
      ingredients: const [],
      nutritionDataComplete: true,
      nutritionPerServing: RecipeNutritionPerServing(
        calories: calories,
        proteinGrams: 10,
        carbsGrams: 20,
        fatGrams: 5,
        satFatGrams: 1,
        fiberGrams: 2,
        sugarGrams: 2,
        sodiumMg: 100,
        servingSizeGrams: 200,
      ),
    );

class _CapturingTransport implements AssistantTransport {
  Map<String, dynamic>? snapshot;

  @override
  Future<AssistantReply> send({
    required String message,
    required List<AssistantTurn> history,
    required String locale,
    Map<String, dynamic>? snapshot,
  }) async {
    this.snapshot = snapshot;
    return const AssistantReply(reply: 'ok', used: 1, limit: 40);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('a Plus member\'s plan snapshot includes planned dishes from the international kitchens', () async {
    final transport = _CapturingTransport();
    final container = ProviderContainer(
      overrides: [
        assistantTransportProvider.overrideWithValue(transport),
        assistantConsentProvider.overrideWith(
          (ref) => AssistantConsentController(store: _GrantedConsentStore(), uid: 'test'),
        ),
        isPremiumProvider.overrideWithValue(true),
        currentUserProvider.overrideWith((ref) => Stream.value(null)),
        mealsProvider.overrideWith((ref) async => [_meal('koshari', 'Koshari', Cuisine.egyptian, 500)]),
        worldMealsProvider.overrideWith((ref) async => [_meal('pomodoro', 'Pasta Pomodoro', Cuisine.italian, 520)]),
        weeklyPlanProvider.overrideWith(
          (ref) => Stream.value(
            WeeklyPlan(days: {
              ...WeeklyPlan.empty().days,
              'mon': ['koshari', 'pomodoro'],
            }),
          ),
        ),
        nutritionProfileProvider.overrideWith((ref) => Stream.value(null)),
      ],
    );
    addTearDown(container.dispose);

    // The same loading Home does before anyone can open the assistant.
    await container.read(allMealsProvider.future);
    await container.read(weeklyPlanProvider.future);
    container.read(assistantConsentProvider);
    await Future<void>.delayed(Duration.zero);

    await container.read(assistantControllerProvider.notifier).send('what is on Monday?');

    final monday = (transport.snapshot!['days'] as Map)['mon'] as List;
    expect(monday.map((e) => (e as Map)['meal']), ['Koshari', 'Pasta Pomodoro']);
    expect(monday.map((e) => (e as Map)['calories']), [500, 520],
        reason: 'an Italian dish must arrive with its name and calories, not as a raw id');
  });
}
