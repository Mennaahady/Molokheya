import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/budget/recipe_cost_calculator.dart';
import '../../core/nutrition/allergen_derivation_service.dart';
import '../../core/nutrition/recipe_nutrition_calculator.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/ingredient.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/favorites_repository.dart';
import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/repositories/portion_preferences_repository.dart';
import '../../data/models/weekly_plan.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/allergen_banner.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cooked_section.dart';
import '../../widgets/cuisine_labels.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/format_quantity.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/ingredient_substitution_button.dart';
import '../../widgets/ingredient_brand_prices.dart';
import '../../widgets/premium_guard.dart';
import '../../widgets/recipe_cost_section.dart';
import '../../widgets/recipe_nutrition_section.dart';
import '../../widgets/recipe_suitability_section.dart';
import '../../widgets/textured_scaffold.dart';

class MealDetailScreen extends ConsumerStatefulWidget {
  final String mealId;

  const MealDetailScreen({super.key, required this.mealId});

  @override
  ConsumerState<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends ConsumerState<MealDetailScreen> {
  int? _servings;

  /// Original ingredient id -> chosen substitute id — client-side only,
  /// never persisted, never touches the stored recipe.
  final Map<String, String> _substitutions = {};

  /// The meal with any active substitutions applied: ingredient list
  /// swapped, and nutrition/tags recalculated from scratch by the same
  /// deterministic services used everywhere else (never hand-adjusted).
  Meal _mealWithSubstitutions(Meal meal, Map<String, Ingredient> ingredientsById, bool isPremium) {
    if (_substitutions.isEmpty || !isPremium) return meal;

    final effectiveRefs = [
      for (final ref in meal.ingredients)
        _substitutions.containsKey(ref.ingredientId)
            ? MealIngredientRef(
                ingredientId: _substitutions[ref.ingredientId]!,
                quantity: ref.quantity,
                unit: ref.unit,
                // A swapped frying oil is still a frying bath, so the
                // eaten share carries over to the substitute.
                consumedFraction: ref.consumedFraction,
              )
            : ref,
    ];
    final substitutedMeal = meal.withIngredients(effectiveRefs);
    final nutritionResult = calculateRecipeNutrition(meal: substitutedMeal, ingredientsById: ingredientsById);
    final costResult = calculateRecipeCost(meal: substitutedMeal, ingredientsById: ingredientsById);
    final tags = deriveRecipeTags([
      for (final ref in effectiveRefs)
        if (ingredientsById[ref.ingredientId] != null) ingredientsById[ref.ingredientId]!,
    ]);

    return substitutedMeal.withIngredients(
      effectiveRefs,
      nutritionPerServing: nutritionResult.perServing,
      nutritionDataComplete: nutritionResult.isComplete,
      tags: tags,
      costPerServing: costResult.perServing,
      costDataComplete: costResult.isComplete,
    );
  }

  /// Persists the portions the stepper is showing.
  ///
  /// Clears [_servings] afterwards so the screen goes back to reading the
  /// saved value: leaving the local override in place would make the save
  /// row vanish while the number stayed, which reads as "did that work?"
  Future<void> _savePortions(
    BuildContext context,
    int servings, {
    required bool forAllMeals,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final uid = ref.read(currentUidProvider);
    final repo = ref.read(portionPreferencesRepositoryProvider);

    if (forAllMeals) {
      await repo.setDefault(uid, servings);
    } else {
      await repo.setForMeal(uid, widget.mealId, servings);
    }
    if (!mounted) return;
    setState(() => _servings = null);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          forAllMeals ? l10n.portionsSavedAllMeals(servings) : l10n.portionsSavedThisMeal(servings),
        ),
      ),
    );
  }

  Future<void> _pickDay(BuildContext context, Meal meal) async {
    final l10n = AppLocalizations.of(context)!;
    final day = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.chooseDayTitle, style: Theme.of(sheetContext).textTheme.titleMedium),
            ),
            for (final d in weekDayOrder)
              ListTile(
                title: Text(labelForDay(l10n, d)),
                onTap: () => Navigator.of(sheetContext).pop(d),
              ),
          ],
        ),
      ),
    );
    if (day == null || !context.mounted) return;

    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    final updatedPlan = currentPlan.addMeal(day: day, mealId: meal.id);
    await ref.read(planRepositoryProvider).save(uid, updatedPlan);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.mealAddedToDay(labelForDay(l10n, day)))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final meal = ref.watch(mealByIdProvider(widget.mealId));
    final ingredientsAsync = ref.watch(ingredientsProvider);
    final profile = ref.watch(nutritionProfileProvider).valueOrNull;
    final isPremium = ref.watch(isPremiumProvider);
    final isFavorite = ref.watch(isMealFavoriteProvider(widget.mealId));

    if (meal == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Opens at what this cook saved: the override for this recipe, else
    // their household size, else one.
    //
    // It used to open at the recipe's own batch size so the ingredient
    // list read exactly as written, with no fractions. That is a property
    // of the recipe, not of the person reading it, and most people are not
    // cooking for the number the recipe happened to assume. A list with a
    // ¼ in it beats one the cook has to divide in their head, and
    // formatCookingQuantity already renders quarter steps as glyphs.
    final portions = ref.watch(portionPreferencesProvider).valueOrNull;
    final servings = _servings ?? portions?.forMeal(widget.mealId) ?? 1;
    final ingredientsById = <String, Ingredient>{
      for (final ingredient in ingredientsAsync.asData?.value ?? const <Ingredient>[]) ingredient.id: ingredient,
    };
    final effectiveMeal = _mealWithSubstitutions(meal, ingredientsById, isPremium);

    return TexturedScaffold(
      appBar: GradientAppBar(
        // The name lives in the body as the page heading, not up here.
        // Between the logo, the back arrow and three actions, the bar has
        // roughly 150 logical pixels left at 375 width, which cut the one
        // label that matters most down to "Okra in ..." — so the bar keeps
        // the logo and the actions, and the full name is always readable
        // below it.
        title: const SizedBox.shrink(),
        actions: [
          IconButton(
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              // Ink, not white: white was for the old green bar and is invisible on
              // the cream header's white button.
              color: isFavorite ? AppTheme.flagRed : AppTheme.darkColor,
            ),
            tooltip: isFavorite ? l10n.unfavoriteCta : l10n.favoriteCta,
            onPressed: () {
              final uid = ref.read(currentUidProvider);
              ref.read(favoritesRepositoryProvider).setFavorite(uid, widget.mealId, !isFavorite);
            },
          ),
        ],
      ),
      body: ListView(
        // targetSdk 36 draws edge to edge, so the last child (the add-to-plan
        // button) sat under the system navigation bar on gesture-nav phones.
        // There is no bottom nav on this screen to absorb the inset.
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          // The category label alone opens the page. The round mark that
          // used to sit above it was a food pictogram, which read as a
          // sticker against an identity that has no illustration anywhere.
          Center(
            child: Text(
              labelForMealCategory(l10n, meal.category),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colorForMealCategory(meal.category),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            meal.name(languageCode),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          // Which kitchen the dish is from, for the foreign ones only, so an
          // Egyptian dish's page is exactly what it was.
          if (meal.cuisine != Cuisine.egyptian) ...[
            const SizedBox(height: 6),
            Text(
              flaggedCuisineLabel(l10n, meal.cuisine),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
          const SizedBox(height: 20),
          if (meal.description(languageCode).isNotEmpty) ...[
            Text(
              meal.description(languageCode),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
          ],
          AllergenBanner(tags: effectiveMeal.tags),
          const SizedBox(height: 16),
          RecipeCostSection(meal: effectiveMeal, servings: servings),
          const SizedBox(height: 16),
          CookedSection(mealId: widget.mealId),
          const SizedBox(height: 16),
          if (profile != null && isPremium) ...[
            RecipeSuitabilitySection(
              meal: effectiveMeal,
              profile: profile,
              ingredientsById: ingredientsById,
              languageCode: languageCode,
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Icon(iconForMealCategory(meal.category)),
              const SizedBox(width: 8),
              Text(labelForMealCategory(l10n, meal.category)),
              const Spacer(),
              Text('${l10n.prepTimeMinutes(meal.prepTimeMin)} · ${l10n.cookTimeMinutes(meal.cookTimeMin)}'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(l10n.servingsLabel, style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                tooltip: l10n.decreaseServings,
                onPressed: servings > 1 ? () => setState(() => _servings = servings - 1) : null,
              ),
              Text('$servings', style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: l10n.increaseServings,
                onPressed: () => setState(() => _servings = servings + 1),
              ),
            ],
          ),
          // Only once the number has actually been changed, so the row is
          // not permanent furniture on a screen nobody came here to
          // configure.
          if (portions != null && servings != portions.forMeal(widget.mealId)) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Spacer(),
                TextButton(
                  onPressed: () => _savePortions(context, servings, forAllMeals: false),
                  child: Text(l10n.portionsSaveThisMeal),
                ),
                const SizedBox(width: 4),
                FilledButton.tonal(
                  onPressed: () => _savePortions(context, servings, forAllMeals: true),
                  child: Text(l10n.portionsSaveAllMeals),
                ),
              ],
            ),
          ],
          const Divider(height: 32),
          Text(l10n.ingredientsHeading, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final ingredientRef in meal.ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 6),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ingredientsById[_substitutions[ingredientRef.ingredientId] ?? ingredientRef.ingredientId]
                                  ?.name(languageCode) ??
                              ingredientRef.ingredientId,
                        ),
                        if (_substitutions.containsKey(ingredientRef.ingredientId))
                          Text(
                            l10n.substitutedBadge,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: Theme.of(context).colorScheme.primary),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    formatIngredientWithUnit(
                        ingredientRef.quantity * servings / meal.servingsDefault,
                        ingredientRef.unit,
                        languageCode,
                        Directionality.of(context)),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (isPremium)
                    IngredientSubstitutionButton(
                      originalIngredientId: ingredientRef.ingredientId,
                      activeSubstituteId: _substitutions[ingredientRef.ingredientId],
                      ingredientsById: ingredientsById,
                      languageCode: languageCode,
                      onChanged: (substituteId) => setState(() {
                        if (substituteId == null) {
                          _substitutions.remove(ingredientRef.ingredientId);
                        } else {
                          _substitutions[ingredientRef.ingredientId] = substituteId;
                        }
                      }),
                    ),
                ],
              ),
            ),
          const Divider(height: 32),
          IngredientBrandPrices(meal: effectiveMeal, ingredientsById: ingredientsById),
          const SizedBox(height: 24),
          Text(l10n.stepsHeading, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final step in meal.steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(radius: 12, child: Text('${step.order}', style: const TextStyle(fontSize: 12))),
                  const SizedBox(width: 12),
                  Expanded(child: Text(step.text(languageCode))),
                ],
              ),
            ),
          // Nutrition sits after the steps rather than between the
          // description and the ingredients. For a free user this section
          // is a full-height "Unlock with Molokheya+" card, and in its old
          // slot it pushed the ingredients off the first screen — the
          // upsell interrupted the recipe it was selling.
          const SizedBox(height: 16),
          PremiumGuard(
            featureTitle: l10n.nutritionSectionTitle,
            showBlurredPreview: false,
            child: RecipeNutritionSection(meal: effectiveMeal, servings: servings),
          ),
          // For every tier. This was hidden on an auto-managed Plus plan,
          // which meant a dish found through the roulette or the browse
          // could not be put on the week from here, while the planner
          // itself allowed it. Plus adds to the Free experience, never
          // takes from it (2026-09-23).
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.calendar_view_week),
            label: Text(l10n.addToPlanButton),
            onPressed: () => _pickDay(context, meal),
          ),
        ],
      ),
    );
  }
}
