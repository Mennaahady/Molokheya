import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:molokheya/main_qa.dart' as qa;
import 'package:molokheya/core/router/app_router.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/ingredient_repository.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/data/repositories/shopping_list_repository.dart';
import 'package:molokheya/data/services/firestore_service.dart';
import 'package:molokheya/features/home/home_screen.dart';
import 'package:molokheya/features/planner/planner_screen.dart';
import 'package:molokheya/features/shopping_list/shopping_list_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('profile navigation and resident-memory baseline',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('locale_code', 'en');
    await qa.main();
    final auth = FirebaseAuth.instance;
    await auth.signInWithEmailAndPassword(
        email: 'e2e@example.test', password: 'LocalQa123!');
    expect(auth.currentUser!.uid, 'qa-e2e');
    final uid = auth.currentUser!.uid;
    final service = FirestoreService();
    final plans = PlanRepository(service);
    final shopping = ShoppingListRepository(service);
    final meals = await MealRepository(service).fetchAll();
    final ingredients = await IngredientRepository(service).fetchAll();
    final meal = meals.firstWhere((row) => row.ingredients.isNotEmpty);
    await plans.save(
        uid, WeeklyPlan.empty().addMeal(day: 'sun', mealId: meal.id));
    await shopping.regenerateFromPlan(
        uid: uid,
        plannedMeals: [meal],
        ingredientsById: {for (final row in ingredients) row.id: row},
        previousItems: []);

    Future<void> visit(String location, Type screen) async {
      appRouter.go(location);
      final finder = find.byType(screen);
      for (var i = 0; i < 80 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(finder, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 700));
    }

    Future<void> cycle() async {
      await visit('/planner', PlannerScreen);
      await visit('/shopping-list', ShoppingListScreen);
      await visit('/home', HomeScreen);
      // Equivalent home-screen idle point, after entrance animations.
      await tester.pump(const Duration(seconds: 2));
    }

    await visit('/home', HomeScreen);
    await cycle();
    await cycle();
    final samples = <Map<String, int>>[
      {'cycles': 0, 'rss_bytes': ProcessInfo.currentRss}
    ];
    await binding.watchPerformance(() async {
      for (var i = 1; i <= 10; i++) {
        await cycle();
        if (i % 5 == 0) {
          samples.add({'cycles': i, 'rss_bytes': ProcessInfo.currentRss});
        }
      }
    }, reportKey: 'planner_shopping_home_frames');
    binding.reportData!['memory_smoke'] = {
      'mode': 'profile',
      'target': 'emulator-5554',
      'warmup_cycles': 2,
      'samples': samples,
      'scope':
          'Resident memory at equivalent idle points. No heap-retaining-path or leak conclusion.',
    };
    expect(tester.takeException(), isNull);
    await plans.save(uid, WeeklyPlan.empty());
    await shopping.regenerateFromPlan(
        uid: uid, plannedMeals: [], ingredientsById: {}, previousItems: []);
    await auth.signOut();
    await tester.pump(const Duration(seconds: 1));
  });
}
