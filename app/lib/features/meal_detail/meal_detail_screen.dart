import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/budget/recipe_cost_calculator.dart';
import '../../core/nutrition/allergen_derivation_service.dart';
import '../../core/nutrition/recipe_nutrition_calculator.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ingredient.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/favorites_repository.dart';
import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/models/weekly_plan.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/allergen_banner.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cooked_section.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/format_quantity.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_medallion.dart';
import '../../widgets/ingredient_substitution_button.dart';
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

    // A premium user with a profile has an app-managed plan (see PlannerScreen
    // and autoRegeneratePremiumPlanProvider) — manually adding a meal here
    // would both bypass its portion/macro personalization and its one-per-
    // category rule, so the manual "add to plan" action is Free-tier only,
    // the same as the Planner tab's own manual controls.
    final isAutoManagedPlan = isPremium && profile != null;

    // Starts at 1 serving regardless of the recipe's own batch size — the
    // ingredient list below already scales by servings/servingsDefault, so
    // this correctly shows a single portion's worth by default; the
    // stepper lets them scale up from there.
    final servings = _servings ??= 1;
    final ingredientsById = <String, Ingredient>{
      for (final ingredient in ingredientsAsync.asData?.value ?? const <Ingredient>[]) ingredient.id: ingredient,
    };
    final effectiveMeal = _mealWithSubstitutions(meal, ingredientsById, isPremium);

    return TexturedScaffold(
      appBar: GradientAppBar(
        title: Text(meal.name(languageCode)),
        actions: [
          IconButton(
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? AppTheme.flagRed : Colors.white,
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
        padding: const EdgeInsets.all(16),
        children: [
          // Landing spot for the medallion flying in from the meal card,
          // and the screen's only visual anchor — before this the page
          // opened straight into italic description text.
          Center(
            child: Hero(
              tag: mealMedallionHeroTag(meal.id),
              child: MealMedallion(category: meal.category, size: 112),
            ),
          ),
          const SizedBox(height: 12),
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
          PremiumGuard(
            featureTitle: l10n.nutritionSectionTitle,
            showBlurredPreview: false,
            child: RecipeNutritionSection(meal: effectiveMeal, servings: servings),
          ),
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
                onPressed: servings > 1 ? () => setState(() => _servings = servings - 1) : null,
              ),
              Text('$servings', style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => setState(() => _servings = servings + 1),
              ),
            ],
          ),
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
                    '${formatQuantity(ingredientRef.quantity * servings / meal.servingsDefault)} ${ingredientRef.unit}',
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
          if (!isAutoManagedPlan) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.calendar_view_week),
              label: Text(l10n.addToPlanButton),
              onPressed: () => _pickDay(context, meal),
            ),
          ],
        ],
      ),
    );
  }
}
