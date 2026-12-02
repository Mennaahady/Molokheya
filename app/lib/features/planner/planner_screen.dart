import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/budget/weekly_plan_cost_calculator.dart';
import '../../core/nutrition/auto_regenerate_premium_plan.dart';
import '../../core/nutrition/meal_rating_service.dart';
import '../../core/nutrition/personalized_weekly_plan_generator.dart';
import '../../core/nutrition/plan_kitchens.dart';
import '../../core/nutrition/reroll_meal_action.dart';
import '../../core/subscription/subscription_service.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_plan_generation_context.dart';
import '../../data/models/shopping_list_item.dart';
import '../../data/models/weekly_plan.dart';
import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/repositories/shopping_list_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/cost_figure.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_hover_preview.dart';
import '../../widgets/textured_scaffold.dart';
import 'add_meal_sheet.dart';
import 'premium_meal_card.dart';
import '../../widgets/shop_front.dart';
import 'share_week_card.dart';
import 'fill_week.dart';
import '../../core/router/push_once.dart';

/// A planned day can reference a meal id that's since vanished from the
/// catalog (rare, but the rest of this screen already guards for it with
/// `?? mealId` fallbacks) — in that case there's nothing to preview, so the
/// row passes through unwrapped instead of showing an empty popup.
Widget _maybeWithHoverPreview(Meal? meal, Widget child) =>
    meal == null ? child : MealHoverPreview(meal: meal, child: child);

class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  /// Which days the shopping-list button pulls from — every day by
  /// default (the previous, only behavior), narrowed by unchecking days
  /// in the list below.
  final Set<String> _selectedDays = Set<String>.from(weekDayOrder);

  Future<void> _removeMeal(String day, String mealId) async {
    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    await ref.read(planRepositoryProvider).save(uid, currentPlan.removeMeal(day: day, mealId: mealId));
  }

  Future<void> _rerollMeal(String day, String mealId) async {
    final l10n = AppLocalizations.of(context)!;
    final changed = await rerollPlannedMeal(ref, day: day, mealId: mealId);
    if (!changed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.noAlternativeMealMessage)));
    }
  }

  /// The premium plan's one manual action — a full reshuffle from the
  /// current profile, rather than per-meal editing (see the module doc on
  /// [autoRegeneratePremiumPlanProvider] for why premium never hand-builds
  /// its plan).
  Future<void> _regenerateNow() async {
    final profile = ref.read(nutritionProfileProvider).valueOrNull;
    if (profile == null) return;
    final pool = buildPlanPool(
      egyptian: await ref.read(mealsProvider.future),
      world: await ref.read(worldMealsProvider.future),
      kitchens: ref.read(planKitchensProvider),
      ratingWeights: ref.read(mealRatingWeightsProvider),
    );
    final plan = generatePersonalizedWeeklyPlan(
      meals: pool.meals,
      profile: profile,
      mealRatingWeights: pool.weights,
    )
        .withGeneratedWeekStart(currentWeekStartId())
        .withGenerationContext(NutritionPlanGenerationContext.fromProfile(profile));
    final uid = ref.read(currentUidProvider);
    await ref.read(planRepositoryProvider).save(uid, plan);
  }

  Future<void> _generateShoppingList(WeeklyPlan plan) async {
    final meals = ref.read(allMealsProvider).valueOrNull ?? const <Meal>[];
    final ingredients = ref.read(ingredientsProvider).valueOrNull ?? const [];
    final ingredientsById = {for (final i in ingredients) i.id: i};
    final selectedMealIds = <String>{
      for (final day in _selectedDays) ...?plan.days[day],
    };
    final plannedMeals = meals.where((m) => selectedMealIds.contains(m.id)).toList();
    final uid = ref.read(currentUidProvider);
    final previousItems =
        ref.read(shoppingListProvider).valueOrNull?.items ?? const <ShoppingListItem>[];

    await ref.read(shoppingListRepositoryProvider).regenerateFromPlan(
          uid: uid,
          plannedMeals: plannedMeals,
          ingredientsById: ingredientsById,
          previousItems: previousItems,
        );

    if (!mounted) return;
    context.go('/shopping-list');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final planAsync = ref.watch(weeklyPlanProvider);
    // Every kitchen, because a week may hold a dish from any of them.
    final meals = ref.watch(allMealsProvider).valueOrNull ?? const <Meal>[];
    final mealsById = {for (final m in meals) m.id: m};
    final ingredients = ref.watch(ingredientsProvider).valueOrNull ?? const [];
    final ingredientsById = {for (final i in ingredients) i.id: i};

    final isPremium = ref.watch(isPremiumProvider);
    final hasProfile = ref.watch(nutritionProfileProvider).valueOrNull != null;
    // Kicks off a silent regenerate whenever the saved plan is stale for
    // the current week — a no-op for Free accounts and for premium
    // accounts without a profile yet (see the provider doc).
    ref.watch(autoRegeneratePremiumPlanProvider);
    final isAutoManaged = isPremium && hasProfile;

    return TexturedScaffold(
      appBar: GradientAppBar(
        title: Text(l10n.planTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.savings_outlined),
            tooltip: l10n.budgetWeekTooltip,
            onPressed: () => context.pushOnce('/budget-week'),
          ),
          if (planAsync.valueOrNull?.plannedMealIds.isNotEmpty ?? false)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: l10n.shareWeekTooltip,
              onPressed: () => showShareWeekDialog(
                context,
                plan: planAsync.requireValue,
                mealsById: mealsById,
              ),
            ),
          if (isPremium) ...[
            // Editing the profile lives one tap further, inside the
            // Nutrition tab this opens — a dedicated "Edit profile" button
            // there (see nutrition_hub_screen.dart), so this app bar
            // doesn't need its own separate shortcut to the same screen.
            IconButton(
              icon: const Icon(Icons.insights_outlined),
              tooltip: l10n.viewProgressTooltip,
              onPressed: () => context.go('/nutrition'),
            ),
            if (hasProfile)
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: l10n.regeneratePlanTooltip,
                onPressed: _regenerateNow,
              ),
          ],
        ],
      ),
      body: planAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.dataLoadError)),
        data: (plan) {
          final hasAnyMeal = plan.plannedMealIds.isNotEmpty;
          final hasSelectedMeal = _selectedDays.any((day) => (plan.days[day] ?? const []).isNotEmpty);
          final allSelected = _selectedDays.length == weekDayOrder.length;
          final noneSelected = _selectedDays.isEmpty;
          // Recomputed on every build, so it tracks adds, removes and
          // rerolls without any state of its own to keep in sync.
          final weekCost = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);

          return Column(
            children: [
              if (!weekCost.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _WeekCostCard(result: weekCost),
                ),
              if (isAutoManaged)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    l10n.autoManagedPlanBanner,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                )
              else if (isPremium && !hasProfile)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        l10n.premiumNoPlanYetMessage,
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => context.pushOnce('/nutrition-profile'),
                        child: Text(l10n.nutritionCreateCta),
                      ),
                    ],
                  ),
                )
              else if (!hasAnyMeal)
                // Was a single line ("Tap a day to add one"): most new free
                // accounts never added a meal. One tap now fills the week.
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: FillMyWeekCard(source: 'planner'),
                ),
              if (hasAnyMeal)
                CheckboxListTile(
                  value: noneSelected ? false : (allSelected ? true : null),
                  tristate: true,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.selectAllDaysLabel, style: Theme.of(context).textTheme.labelLarge),
                  subtitle: Text(
                    l10n.selectAllDaysHint,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  onChanged: (_) => setState(() {
                    if (allSelected) {
                      _selectedDays.clear();
                    } else {
                      _selectedDays
                        ..clear()
                        ..addAll(weekDayOrder);
                    }
                  }),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: weekDayOrder.length,
                  itemBuilder: (context, index) {
                    final day = weekDayOrder[index];
                    final dayMealIds = plan.days[day] ?? const <String>[];
                    return ShopCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListTile(
                            leading: dayMealIds.isEmpty
                                ? null
                                : Checkbox(
                                    value: _selectedDays.contains(day),
                                    onChanged: (checked) => setState(() {
                                      if (checked ?? false) {
                                        _selectedDays.add(day);
                                      } else {
                                        _selectedDays.remove(day);
                                      }
                                    }),
                                  ),
                            title: Text(
                              labelForDay(l10n, day),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            // Adding and removing stay available on Plus.
                            // Auto-management used to take them away, so
                            // upgrading lost the one thing the Free planner
                            // did; now it only adds the reroll and the
                            // generated week (2026-09-23).
                            trailing: IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: l10n.addMealToDay,
                              onPressed: () => showAddMealSheet(context, ref, day),
                            ),
                            onTap: () => showAddMealSheet(context, ref, day),
                          ),
                          if (dayMealIds.isEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: Text(
                                isAutoManaged ? l10n.noSuitableMealForDayMessage : l10n.tapToChoose,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.outline,
                                    ),
                              ),
                            )
                          else
                            for (final mealId in dayMealIds)
                              if (isPremium && mealsById[mealId] != null)
                                Padding(
                                  padding: const EdgeInsets.only(left: 12, right: 12),
                                  child: PremiumMealCard(
                                    meal: mealsById[mealId]!,
                                    ingredientsById: ingredientsById,
                                    onRemove: () => _removeMeal(day, mealId),
                                    onReroll: isAutoManaged ? () => _rerollMeal(day, mealId) : null,
                                  ),
                                )
                              else
                                _maybeWithHoverPreview(
                                  mealsById[mealId],
                                  ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
                                    title: Text(mealsById[mealId]?.name(languageCode) ?? mealId),
                                    // Cost moves out of the subtitle and up
                                    // beside the remove button, in the same
                                    // green figure the total above uses, so
                                    // the rows visibly add up to the
                                    // headline rather than reading as
                                    // unrelated grey captions. Whole dishes
                                    // here too, which the card above labels
                                    // once for the whole screen.
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (mealsById[mealId]?.costPerServing != null &&
                                            mealsById[mealId]!.costDataComplete)
                                          CostFigure(
                                            egp: mealsById[mealId]!
                                                .costPerServing!
                                                .scaledBy(mealsById[mealId]!.servingsDefault)
                                                .egp,
                                          ),
                                        IconButton(
                                          icon: const Icon(Icons.close, size: 20),
                                          tooltip: l10n.removeItem,
                                          onPressed: () => _removeMeal(day, mealId),
                                        ),
                                      ],
                                    ),
                                    onTap: () => context.pushOnce('/meal/$mealId'),
                                  ),
                                ),
                          const SizedBox(height: 4),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.shopping_cart_outlined),
                    label: Text(l10n.generateShoppingListButton),
                    onPressed: hasSelectedMeal ? () => _generateShoppingList(plan) : null,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The running total at the top of the planner: what this week's plan
/// costs to cook, recomputed from the plan on every build.
///
/// Given a card and a headline figure rather than a quiet summary line
/// because it is the number nothing else in the category shows. Honesty
/// rules on it are strict: it says "estimated", it says the figures are
/// whole dishes rather than servings, and when some planned meals have no
/// price yet it says how many so the total is never mistaken for a
/// complete one.
class _WeekCostCard extends StatelessWidget {
  final WeeklyPlanCostResult result;

  const _WeekCostCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final nonePriced = result.pricedMealCount == 0;

    return StickerCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    l10n.weekCostTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!nonePriced) ...[
                  const SizedBox(width: 12),
                  // Flexible so the caption, which is longer than the
                  // amount above it and longer again in Arabic, gives way
                  // rather than pushing the row past the card edge.
                  Flexible(
                    child: CostFigure(
                      egp: result.totalEgp,
                      size: CostFigureSize.hero,
                      caption: l10n.weekCostCaption,
                    ),
                  ),
                ],
              ],
            ),
            if (nonePriced)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.weekCostNonePriced,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              )
            else if (!result.isComplete)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.weekCostPartialNote(result.pricedMealCount, result.plannedMealCount),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
