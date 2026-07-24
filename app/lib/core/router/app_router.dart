import 'package:go_router/go_router.dart';

import '../../features/favorites/favorites_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/meal_detail/meal_detail_screen.dart';
import '../../features/nutrition_hub/nutrition_hub_screen.dart';
import '../../features/nutrition_profile/nutrition_profile_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shopping_list/shopping_list_screen.dart';
import '../../features/subscription/subscription_screen.dart';
import '../../features/what_can_i_cook/what_can_i_cook_screen.dart';
import 'scaffold_with_nav_bar.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) => ScaffoldWithNavBar(child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(path: '/planner', builder: (context, state) => const PlannerScreen()),
        GoRoute(
          path: '/shopping-list',
          builder: (context, state) => const ShoppingListScreen(),
        ),
        // '/search' (ingredient search / IngredientSearchScreen) temporarily
        // removed — see scaffold_with_nav_bar.dart for how to restore it.
        GoRoute(path: '/nutrition', builder: (context, state) => const NutritionHubScreen()),
        GoRoute(path: '/subscription', builder: (context, state) => const SubscriptionScreen()),
      ],
    ),
    // '/settings' is reached via the header gear icon (see GradientAppBar),
    // not a bottom-nav tab, so it stays outside the shell as a normal
    // full-screen push with a back arrow.
    GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    GoRoute(
      path: '/meal/:id',
      builder: (context, state) =>
          MealDetailScreen(mealId: state.pathParameters['id']!),
    ),
    // '/pick-meal' (MealPickerScreen) retired in favor of the in-place
    // add-meal bottom sheet (see planner/add_meal_sheet.dart) — the screen
    // file is untouched if this ever needs to come back.
    GoRoute(
      path: '/what-can-i-cook',
      builder: (context, state) => const WhatCanICookScreen(),
    ),
    GoRoute(
      path: '/nutrition-profile',
      builder: (context, state) => const NutritionProfileScreen(),
    ),
    GoRoute(
      path: '/favorites',
      builder: (context, state) => const FavoritesScreen(),
    ),
  ],
);
