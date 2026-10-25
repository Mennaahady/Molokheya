import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/budget/weekly_plan_cost_calculator.dart';
import '../../core/nutrition/reroll_meal_action.dart';
import '../../core/services/home_recommendation_service.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/meal.dart';
import '../../data/models/shopping_list_item.dart';
import '../../data/models/today_suggestion.dart';
import '../../data/models/weekly_plan.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/repositories/shopping_list_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/brand_header_band.dart';
import '../../widgets/shop_front.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_card.dart';
import '../../widgets/molokheya_plus_icon.dart' show GoldPlusBadge;
import '../../widgets/textured_scaffold.dart';
import '../nutrition_hub/planner_nutrition_summary.dart';
import 'budget_meal_finder_card.dart';
import 'category_browse_buttons.dart';
import 'food_roulette_section.dart';
import 'home_hero_section.dart';
import 'international_kitchens_card.dart';
import 'today_suggestion_card.dart';
import 'week_planner_preview.dart';
import 'what_can_i_cook_card.dart';

/// The meal-name search query, live-filtering the catalog as the user
/// types — kept as a plain query-string provider (not tied into
/// mealsProvider itself) so it's trivial to reset and doesn't affect any
/// other screen watching the meal list.
final _mealSearchQueryProvider = StateProvider<String>((ref) => '');

/// Binds an amount to its currency with a non-breaking space before it is
/// interpolated into a sentence, so "120 EGP" cannot be split by a wrap.
/// Same reason as meal_card.dart's `_metaLine` and [CostFigure]: at 375
/// width these lines sit close enough to the edge that Flutter breaks at
/// the last ordinary space and strands "EGP" on its own.
String _nbsp(String amount) => amount.replaceAll(' ', ' ');

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _shownReadyBanner = false;

  /// The nutrition-profile save flow lands here (not the Profile tab)
  /// after (re)generating a plan, since this is where the plan is actually
  /// shown — see nutrition_profile_screen.dart's redirect.
  void _maybeShowReadyBanner(BuildContext context) {
    if (_shownReadyBanner) return;
    final extra = GoRouterState.of(context).extra;
    if (extra is! Map || extra['justGenerated'] != true) return;
    _shownReadyBanner = true;
    final l10n = AppLocalizations.of(context)!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.planReadyTitle)));
    });
  }

  void _openSuggestion(BuildContext context, TodaySuggestion suggestion) {
    switch (suggestion.kind) {
      case TodaySuggestionKind.plannerMissingIngredients:
      case TodaySuggestionKind.shoppingListNearRecipe:
      case TodaySuggestionKind.weatherLight:
        // Ingredient search is temporarily disabled; the shopping list is
        // the closest stand-in for "go see what you still need."
        context.push('/shopping-list');
        break;
      case TodaySuggestionKind.pantryIdea:
        context.push('/what-can-i-cook');
        break;
      case TodaySuggestionKind.friday:
      case TodaySuggestionKind.timeBasedDinner:
      case TodaySuggestionKind.discovery:
        if (suggestion.mealId != null) {
          context.push('/meal/${suggestion.mealId}');
        } else {
          context.push('/shopping-list');
        }
        break;
    }
  }

  Future<void> _rerollMeal(BuildContext context, String day, String mealId) async {
    final l10n = AppLocalizations.of(context)!;
    final changed = await rerollPlannedMeal(ref, day: day, mealId: mealId);
    if (!changed && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.noAlternativeMealMessage)));
    }
  }

  /// Staggers the home sections in using the app's one standard arrival
  /// motion ([FadeSlideIn]) rather than a second, competing one. The delay
  /// comes from a fixed section index, not the child's position in the
  /// list, so the conditional search-results block appearing mid-list
  /// doesn't reshuffle everyone's timing. The [ValueKey] keeps each
  /// section's controller alive across rebuilds, so typing in the search
  /// field never replays the entrance. Clamped so the last section still
  /// lands under half a second.
  /// Keeps the green field under a transparent app bar while the screen
  /// has no band of its own yet (loading, error).
  Widget _beforeContent(BuildContext context, bool bandLayout, Widget child) {
    if (!bandLayout) return child;
    return Column(
      children: [
        const BrandHeaderBand(child: SizedBox.shrink()),
        Expanded(child: child),
      ],
    );
  }

  Widget _section(String id, int step, Widget child) {
    return FadeSlideIn(
      key: ValueKey('home-section-$id'),
      delay: Duration(milliseconds: step.clamp(0, 8) * 55),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    _maybeShowReadyBanner(context);
    final l10n = AppLocalizations.of(context)!;
    final mealsAsync = ref.watch(mealsProvider);
    final plan = ref.watch(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    final shoppingListItems =
        ref.watch(shoppingListProvider).valueOrNull?.items ?? const <ShoppingListItem>[];
    final isPremium = ref.watch(isPremiumProvider);
    final nutritionProfile = ref.watch(nutritionProfileProvider).valueOrNull;
    final hasPersonalizedPlan = isPremium && nutritionProfile != null;

    // Every tier opens on the band holding the greeting and search, so the
    // app bar runs flush into it; the loading and error states paint the
    // same band so nothing green appears and then vanishes.
    const bandLayout = true;

    return TexturedScaffold(
      appBar: GradientAppBar(
        flushBottom: bandLayout,
        transparentBackground: bandLayout,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.appTitle),
            if (isPremium) ...[
              const SizedBox(width: 4),
              const GoldPlusBadge(size: 16),
            ],
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: l10n.historyTitle,
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: const Icon(Icons.favorite_border),
            tooltip: l10n.favoritesTitle,
            onPressed: () => context.push('/favorites'),
          ),
        ],
      ),
      body: mealsAsync.when(
        // These two need the green field as well: the app bar is
        // transparent in this layout, so without it the title and icons
        // would be white on cream and effectively invisible.
        loading: () => _beforeContent(
          context,
          bandLayout,
          const Center(child: CircularProgressIndicator()),
        ),
        error: (error, stackTrace) => _beforeContent(
          context,
          bandLayout,
          Center(child: Text(error.toString())),
        ),
        data: (meals) {
          // `meals` is the Egyptian catalogue, the pool Home suggests and
          // spins from. The plan may hold a dish from any kitchen, so the
          // lookup behind its cost, preview and summary uses all of them.
          final allMeals = ref.watch(allMealsProvider).valueOrNull ?? meals;
          final mealsById = {for (final m in allMeals) m.id: m};
          final hasWorldMeals = ref.watch(worldMealsProvider).valueOrNull?.isNotEmpty ?? false;

          // One home for both tiers. Plus used to swap this whole page for
          // a bare nutrition summary, so paying took away the roulette, the
          // budget finder, "what can I cook" and the category browse: the
          // parts people enjoyed. Now the summary of today's plan and
          // targets takes the "for you today" slot, and everything else
          // stays. Nothing here fights the plan: the roulette already
          // filters on the profile, and anything added by hand from these
          // sections is kept by the generator (see
          // autoRegeneratePremiumPlanProvider).
          final now = DateTime.now();
          final suggestion = pickTodaySuggestion(
            plan: plan,
            meals: meals,
            shoppingListItems: shoppingListItems,
            now: now,
          );
          final upcoming = upcomingPlannedMeals(plan, now);
          // The whole current week, not just the upcoming days the
          // preview below shows, and the same call the planner makes,
          // so Home and the planner can never quote two different
          // numbers for the same week.
          final weekCost = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);
          final languageCode = Localizations.localeOf(context).languageCode;
          final searchQuery = ref.watch(_mealSearchQueryProvider).trim().toLowerCase();
          final searchResults = searchQuery.isEmpty
              ? const <Meal>[]
              : meals.where((m) => m.name(languageCode).toLowerCase().contains(searchQuery)).toList();

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              // Greeting and search sit on the brand's green field rather
              // than on cream, so the app opens on the same surface as the
              // site and the share card. The search field is given an
              // explicit light fill here: the themed one is a translucent
              // tint meant for cream, and it disappears against green.
              _section('hero', 0, BrandHeaderBand(
                        flatBottom: true,
                        child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HomeHeroSection(onDark: true),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: InputDecoration(
                        hintText: l10n.searchMealsHint,
                        prefixIcon: const Icon(Icons.search, color: AppTheme.primaryGreen),
                        filled: true,
                        fillColor: Colors.white,
                        hintStyle: TextStyle(color: AppTheme.darkColor.withValues(alpha: 0.45)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppTheme.inputRadius),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppTheme.inputRadius),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppTheme.inputRadius),
                          borderSide: const BorderSide(color: AppTheme.accentGold, width: 2),
                        ),
                      ),
                      style: const TextStyle(color: AppTheme.darkColor),
                      onChanged: (value) =>
                          ref.read(_mealSearchQueryProvider.notifier).state = value,
                    ),
                  ],
                ),
              )),
              // The awning hangs from the green band, like a shop front. Its
              // own section index keeps it fading in with the band.
              const AwningStripe(),
              if (searchQuery.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: searchResults.isEmpty
                      ? Text(
                          l10n.noMealSearchResults,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        )
                      : Column(
                          children: [
                            for (final meal in searchResults) ...[
                              MealCard(meal: meal, onTap: () => context.push('/meal/${meal.id}')),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ),
                ),
              _section('for-you-heading', 1, Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(l10n.forYouTodayTitle, style: Theme.of(context).textTheme.titleMedium),
              )),
              // Plus with a profile gets today's plan against its targets
              // here, with reroll on each card. Not in addition to the
              // suggestion card: that one is a single pick for the day, and
              // the summary already lists the day, so both together showed
              // the same meal twice in one scroll.
              _section('today-suggestion', 2, Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: hasPersonalizedPlan
                    ? PlannerNutritionSummary(
                        plan: plan,
                        mealsById: mealsById,
                        targets: nutritionProfile.targets,
                        onReroll: (day, mealId) => _rerollMeal(context, day, mealId),
                      )
                    : TodaySuggestionCard(
                        suggestion: suggestion,
                        relatedMeal: suggestion.mealId != null ? mealsById[suggestion.mealId] : null,
                        onCta: () => _openSuggestion(context, suggestion),
                      ),
              )),
              if (meals.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.featuredMealsTitle,
                        style: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      Text(
                        l10n.featuredMealsSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                FoodRouletteSection(
                  allMeals: meals,
                  onMealTap: (meal) => context.push('/meal/${meal.id}'),
                  // Present when the "hungry and no idea what to cook?"
                  // reminder was tapped, see app.dart.
                  autoSpinToken: GoRouterState.of(context).uri.queryParameters['surprise'],
                  // Already watched above for the plan card. The roulette
                  // used to pick uniformly over the category and could hand
                  // someone a dish containing an allergen they declared
                  // strict at onboarding; it filters on this now.
                  nutritionProfile: nutritionProfile,
                ),
              ],
              _section('budget-finder', 4, Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: BudgetMealFinderCard(onTap: () => context.push('/budget-meal-finder')),
              )),
              // Hidden unless the World Kitchens collections could
              // be read, so Home is exactly what it was if they cannot.
              if (hasWorldMeals)
                _section('kitchens', 4, Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: InternationalKitchensCard(onTap: () => context.push('/kitchens')),
                )),
              _section('week-heading', 5, Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    // Non-flex, so it takes only the ~85 logical pixels it
                    // needs. It used to be Expanded, which with a Flexible
                    // beside it split the row evenly and forced this short
                    // heading to sit on half of it doing nothing.
                    Text(l10n.yourWeekTitle, style: Theme.of(context).textTheme.titleMedium),
                    // What the week costs, sitting on the heading itself
                    // rather than buried in the preview below it. Hidden
                    // entirely when nothing is planned or nothing is
                    // priced, so the line never appears as "about 0 EGP".
                    if (!weekCost.isEmpty && weekCost.pricedMealCount > 0) ...[
                      const SizedBox(width: 12),
                      // The variable-length side gets all the slack: the
                      // heading is measured first, so this takes the whole
                      // remainder — about 238 pixels at 375 width, against
                      // the ~220 that "This week's dishes: about 1103 EGP"
                      // needs. Under the old even split it had ~160 and a
                      // four-figure week wrapped, stranding the amount on a
                      // line of its own.
                      //
                      // Expanded rather than Flexible so it still ends
                      // flush with the right margin: a loose fit would
                      // shrink to the text and leave a gap after it, since
                      // nothing else in the row expands any more.
                      Expanded(
                        child: Text(
                          // The amount is joined with a non-breaking space
                          // before it goes into the sentence, so "120 EGP"
                          // can never split even in the longest case this
                          // row holds — the "so far" wording at a larger
                          // text scale, where it does still wrap.
                          weekCost.isComplete
                              ? l10n.homeWeekCostLine(_nbsp(formatCostEgp(l10n, weekCost.totalEgp)))
                              : l10n.homeWeekCostPartial(_nbsp(formatCostEgp(l10n, weekCost.totalEgp))),
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: AppTheme.greenText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
              )),
              _section('week-preview', 6, Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: WeekPlannerPreview(
                  upcoming: upcoming,
                  mealsById: mealsById,
                  onMealTap: (meal) => context.push('/meal/${meal.id}'),
                  onViewPlanner: () => context.go('/planner'),
                ),
              )),
              _section('what-can-i-cook', 7, Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: WhatCanICookCard(onTap: () => context.push('/what-can-i-cook')),
              )),
              _section('category-heading', 8, Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(l10n.browseByCategoryTitle, style: Theme.of(context).textTheme.titleMedium),
              )),
              _section('category-buttons', 9, Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: CategoryBrowseButtons(
                  meals: meals,
                  onMealTap: (meal) => context.push('/meal/${meal.id}'),
                ),
              )),
            ],
          );
        },
      ),
    );
  }
}
