import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:molokheya/main_qa.dart' as qa;
import 'package:molokheya/core/localization/locale_controller.dart';
import 'package:molokheya/core/router/app_router.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/ingredient_repository.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/data/repositories/shopping_list_repository.dart';
import 'package:molokheya/data/services/firestore_service.dart';
import 'package:molokheya/features/planner/planner_screen.dart';
import 'package:molokheya/features/shopping_list/shopping_list_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('local account plan and shopping persist, render and translate',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('locale_code', 'en');
    await qa.main();
    expect(Firebase.app().options.projectId, 'demo-molokheya-qa');
    final auth = FirebaseAuth.instance;
    await auth.signInWithEmailAndPassword(
        email: 'e2e@example.test', password: 'LocalQa123!');
    final uid = auth.currentUser!.uid;
    expect(uid, 'qa-e2e');
    final db = FirebaseFirestore.instance;
    final service = FirestoreService();
    final meals = await MealRepository(service).fetchAll();
    final ingredients = await IngredientRepository(service).fetchAll();
    expect(meals.length, greaterThan(100));
    expect(ingredients, isNotEmpty);
    final meal = meals.firstWhere((meal) => meal.ingredients.isNotEmpty);
    final plans = PlanRepository(service);
    final shopping = ShoppingListRepository(service);
    await plans.save(
        uid, WeeklyPlan.empty().addMeal(day: 'sun', mealId: meal.id));
    final saved = await service
        .weeklyPlanDoc(uid)
        .get(const GetOptions(source: Source.server));
    expect(saved.data()!.days['sun'], contains(meal.id));
    await shopping.regenerateFromPlan(
        uid: uid,
        plannedMeals: [meal],
        ingredientsById: {for (final item in ingredients) item.id: item},
        previousItems: []);
    var list = (await service
            .shoppingListDoc(uid)
            .get(const GetOptions(source: Source.server)))
        .data()!;
    expect(list.items.length, meal.ingredients.length);
    final item = list.items.first;
    await shopping.setPurchased(uid, list.items, item.id, true);
    list = (await service
            .shoppingListDoc(uid)
            .get(const GetOptions(source: Source.server)))
        .data()!;
    expect(list.items.firstWhere((row) => row.id == item.id).purchased, isTrue);

    Future<void> visible(Finder finder) async {
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        if (finder.evaluate().isNotEmpty) return;
      }
      expect(finder, findsWidgets);
    }

    appRouter.go('/planner');
    await visible(find.byType(PlannerScreen));
    await visible(find.textContaining(meal.nameEn));
    appRouter.go('/shopping-list');
    await visible(find.byType(ShoppingListScreen));
    final context = tester.element(find.byType(ShoppingListScreen));
    final container = ProviderScope.containerOf(context);
    await container
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('ar'));
    await tester.pump(const Duration(seconds: 1));
    expect(Directionality.of(tester.element(find.byType(ShoppingListScreen))),
        TextDirection.rtl);
    await container
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('en'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    // Only the explicitly disposable local account is cleaned up.
    expect(db.app.options.projectId, 'demo-molokheya-qa');
    await plans.save(uid, WeeklyPlan.empty());
    await shopping.regenerateFromPlan(
        uid: uid, plannedMeals: [], ingredientsById: {}, previousItems: []);
    await auth.signOut();
    await tester.pump(const Duration(seconds: 1));
  });
}
