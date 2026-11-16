import 'package:go_router/go_router.dart';

import '../../features/budget_week/budget_week_screen.dart';
import '../../features/budget_meal_finder/budget_meal_finder_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/international_kitchens/international_kitchens_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/meal_discovery_screen.dart';
import '../../features/legal/privacy_policy_screen.dart';
import '../../features/legal/terms_of_service_screen.dart';
import '../../features/meal_detail/meal_detail_screen.dart';
import '../../features/nutrition_hub/log_meal_screen.dart';
import '../../features/nutrition_hub/nutrition_hub_screen.dart';
import '../../features/nutrition_profile/nutrition_profile_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shopping_list/shopping_list_screen.dart';
import '../../features/subscription/subscription_screen.dart';
import '../../features/what_can_i_cook/what_can_i_cook_screen.dart';
import 'page_transitions.dart';
import 'scaffold_with_nav_bar.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) => ScaffoldWithNavBar(child: child),
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) =>
              fadeSlidePage(state, const HomeScreen()),
        ),
        GoRoute(
          path: '/planner',
          pageBuilder: (context, state) =>
              fadeSlidePage(state, const PlannerScreen()),
        ),
        GoRoute(
          path: '/shopping-list',
          pageBuilder: (context, state) =>
              fadeSlidePage(state, const ShoppingListScreen()),
        ),
        // '/search' (ingredient search / IngredientSearchScreen) temporarily
        // removed — see scaffold_with_nav_bar.dart for how to restore it.
        GoRoute(
          path: '/nutrition',
          pageBuilder: (context, state) =>
              fadeSlidePage(state, const NutritionHubScreen()),
        ),
        GoRoute(
          path: '/subscription',
          pageBuilder: (context, state) =>
              fadeSlidePage(state, const SubscriptionScreen()),
        ),
      ],
    ),
    GoRoute(
        path: '/explore',
        pageBuilder: (context, state) =>
            fadeSlidePage(state, const ExploreMealsScreen())),
    GoRoute(
        path: '/surprise',
        pageBuilder: (context, state) =>
            fadeSlidePage(state, const SurpriseMealScreen())),
    // '/settings' is reached via the header gear icon (see GradientAppBar),
    // not a bottom-nav tab, so it stays outside the shell as a normal
    // full-screen push with a back arrow.
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const SettingsScreen()),
    ),
    GoRoute(
      path: '/meal/:id',
      pageBuilder: (context, state) => fadeSlidePage(
          state, MealDetailScreen(mealId: state.pathParameters['id']!)),
    ),
    // '/pick-meal' (MealPickerScreen) retired in favor of the in-place
    // add-meal bottom sheet (see planner/add_meal_sheet.dart) — the screen
    // file is untouched if this ever needs to come back.
    GoRoute(
      path: '/what-can-i-cook',
      pageBuilder: (context, state) => fadeSlidePage(state,
          WhatCanICookScreen(kitchen: state.uri.queryParameters['kitchen'])),
    ),
    GoRoute(
      path: '/budget-week',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const BudgetWeekScreen()),
    ),
    GoRoute(
      path: '/budget-meal-finder',
      pageBuilder: (context, state) => fadeSlidePage(
          state,
          BudgetMealFinderScreen(
              kitchen: state.uri.queryParameters['kitchen'])),
    ),
    GoRoute(
      path: '/kitchens',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const InternationalKitchensScreen()),
    ),
    GoRoute(
      path: '/log-meal',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const LogMealScreen()),
    ),
    GoRoute(
      path: '/nutrition-profile',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const NutritionProfileScreen()),
    ),
    GoRoute(
      path: '/favorites',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const FavoritesScreen()),
    ),
    GoRoute(
      path: '/history',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const HistoryScreen()),
    ),
    GoRoute(
      path: '/terms',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const TermsOfServiceScreen()),
    ),
    GoRoute(
      path: '/privacy',
      pageBuilder: (context, state) =>
          fadeSlidePage(state, const PrivacyPolicyScreen()),
    ),
  ],
);
