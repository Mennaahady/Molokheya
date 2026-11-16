import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/review/review_prompt.dart';
import '../../core/analytics/analytics.dart';

import '../../core/nutrition/planned_nutrition_service.dart';
import '../../core/nutrition/recipe_suitability_service.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/weekly_plan.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cuisine_labels.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/format_nutrition_units.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;

/// Adding a meal to a day used to mean leaving the planner entirely for a
/// full-screen, scroll-heavy picker — building out a whole week could take
/// close to 20 taps. This collapses that into: tap a category chip, pick
/// from the dropdown that opens, done — without ever leaving the planner
/// screen, and it stays open so multiple meals can be added to the same day
/// back to back.
///
/// On phone-width screens this shows as a bottom sheet (the familiar mobile
/// pattern); on wider viewports (tablet/desktop/web) a bottom-anchored sheet
/// reads as oddly stranded near the bottom of a tall window, so it shows as
/// a centered dialog instead.
///
/// With a Plus profile the sheet abides by it: meals that break a hard rule
/// (an allergy, halal, syami, an excluded ingredient) are not offered at
/// all, and each remaining meal says whether its calories still fit what
/// is left of the day's target. Same judgement the generator makes, so a
/// week picked by hand and a generated week are held to one standard.
/// "{n} kcal left for today", or once the day is already past its target,
/// "{n} kcal over today's target". The arithmetic below can go negative and
/// build 15 printed it as "-99 kcal left for today", which is a correct
/// number and a sentence nobody would say. The sign belongs in the words.
String calorieBudgetLine(AppLocalizations l10n, double remainingCalories) {
  final rounded = remainingCalories.round();
  final figure = formatKcal(l10n, rounded.abs().toString());
  return rounded < 0 ? l10n.addSheetOverCalories(figure) : l10n.addSheetRemainingCalories(figure);
}

Future<void> showAddMealSheet(BuildContext context, WidgetRef ref, String day) {
  final isWide = MediaQuery.sizeOf(context).width >= 600;
  if (isWide) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: _AddMealSheet(day: day),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) => _AddMealSheet(day: day),
  );
}

class _AddMealSheet extends ConsumerStatefulWidget {
  final String day;

  const _AddMealSheet({required this.day});

  @override
  ConsumerState<_AddMealSheet> createState() => _AddMealSheetState();
}

class _AddMealSheetState extends ConsumerState<_AddMealSheet> {
  /// Which kitchen's dishes the category chips offer. Egypt until the person
  /// picks otherwise, so the sheet opens exactly as it always has.
  Cuisine _kitchen = Cuisine.egyptian;

  String get day => widget.day;

  Future<void> _addMeal(WidgetRef ref, Meal meal) async {
    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    await ref.read(planRepositoryProvider).save(uid, currentPlan.addMeal(day: day, mealId: meal.id));
    ref.read(analyticsProvider).log(AnalyticsEvents.planMealAdded);
    ref.read(reviewPromptProvider).notePlanned();
  }

  Future<void> _removeMeal(WidgetRef ref, String mealId) async {
    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    await ref.read(planRepositoryProvider).save(uid, currentPlan.removeMeal(day: day, mealId: mealId));
  }

  /// Opens a dropdown-style popup menu of [categoryMeals], anchored right
  /// below the tapped chip (found via [chipContext], which must belong to
  /// the chip itself — a plain [Builder] per chip gives each one its own
  /// context for this).
  Future<void> _pickFromCategory(
    BuildContext chipContext,
    WidgetRef ref,
    List<Meal> categoryMeals,
    String languageCode, {
    required double? remainingCalories,
  }) async {
    final l10n = AppLocalizations.of(chipContext)!;
    final button = chipContext.findRenderObject() as RenderBox;
    final overlay = Overlay.of(chipContext).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset(0, button.size.height), ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    final selected = await showMenu<Meal>(
      context: chipContext,
      position: position,
      color: Theme.of(chipContext).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.inputRadius)),
      constraints: const BoxConstraints(maxHeight: 360),
      items: [
        for (final meal in categoryMeals)
          PopupMenuItem<Meal>(
            value: meal,
            child: _MealMenuRow(
              meal: meal,
              languageCode: languageCode,
              note: _noteFor(l10n, meal, remainingCalories),
              fits: remainingCalories == null ||
                  meal.nutritionPerServing == null ||
                  meal.nutritionPerServing!.calories <= remainingCalories,
            ),
          ),
      ],
    );
    if (selected != null) await _addMeal(ref, selected);
  }

  String? _noteFor(AppLocalizations l10n, Meal meal, double? remainingCalories) {
    final kcal = meal.nutritionPerServing?.calories;
    if (kcal == null) return null;
    final figure = formatKcal(l10n, kcal.round().toString());
    if (remainingCalories == null) return figure;
    return '$figure · ${kcal <= remainingCalories ? l10n.addSheetFitsDay : l10n.addSheetOverDay}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    // Lookups (the chips of what is already added, the day's calories) use
    // every kitchen, because a day may already hold a dish from any of them.
    // What the category chips offer is only the chosen kitchen's.
    final allMeals = ref.watch(allMealsProvider).valueOrNull ?? const <Meal>[];
    final hasWorldMeals = ref.watch(worldMealsProvider).valueOrNull?.isNotEmpty ?? false;
    final meals = mealsForCuisine(allMeals, _kitchen);
    final plan = ref.watch(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    final addedMealIds = plan.days[day] ?? const <String>[];
    final mealsById = {for (final m in allMeals) m.id: m};

    final isPremium = ref.watch(isPremiumProvider);
    final NutritionProfile? profile = isPremium ? ref.watch(nutritionProfileProvider).valueOrNull : null;
    final remainingCalories =
        // Same scaled-portion sum Home and the nutrition hub show, so the
        // 'left for today' figure here matches the one the user just read.
        // Build 16 summed one serving per meal and said 186 left while Home
        // said 10.
        profile == null
            ? null
            : profile.targets.calories -
                plannedNutritionForDay(plan: plan, day: day, mealsById: mealsById).calories;

    var hiddenCount = 0;
    final mealsByCategory = <MealCategory, List<Meal>>{};
    for (final category in mealCategoryOrder) {
      final offered = <Meal>[];
      for (final meal in meals) {
        if (meal.category != category) continue;
        if (profile != null && !evaluateRecipeSuitability(meal: meal, profile: profile).isAllowed) {
          hiddenCount++;
          continue;
        }
        offered.add(meal);
      }
      mealsByCategory[category] = offered;
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    labelForDay(l10n, day),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.check_circle),
                  tooltip: l10n.doneButton,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (addedMealIds.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mealId in addedMealIds)
                    Chip(
                      label: Text(mealsById[mealId]?.name(languageCode) ?? mealId),
                      onDeleted: () => _removeMeal(ref, mealId),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            // Only offered when there is something besides Egypt to pick, so
            // the sheet is unchanged if the foreign dishes cannot be read.
            if (hasWorldMeals) ...[
              KitchenDropdown(
                value: _kitchen,
                onChanged: (cuisine) => setState(() => _kitchen = cuisine ?? Cuisine.egyptian),
              ),
              const SizedBox(height: 16),
            ],
            Text(l10n.chooseCategoryPrompt, style: Theme.of(context).textTheme.titleSmall),
            if (remainingCalories != null) ...[
              const SizedBox(height: 4),
              Text(
                hiddenCount > 0
                    ? '${calorieBudgetLine(l10n, remainingCalories)} · ${l10n.addSheetHiddenNote}'
                    : calorieBudgetLine(l10n, remainingCalories),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final category in mealCategoryOrder)
                  if (mealsByCategory[category]!.isNotEmpty)
                    Builder(
                      builder: (chipContext) => ActionChip(
                        avatar: Icon(iconForMealCategory(category), size: 18, color: Colors.white),
                        label: Text(labelForMealCategory(l10n, category)),
                        backgroundColor: colorForMealCategory(category),
                        labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        onPressed: () => _pickFromCategory(
                          chipContext,
                          ref,
                          mealsByCategory[category]!,
                          languageCode,
                          remainingCalories: remainingCalories,
                        ),
                      ),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MealMenuRow extends StatelessWidget {
  final Meal meal;
  final String languageCode;
  final String? note;
  final bool fits;

  const _MealMenuRow({required this.meal, required this.languageCode, required this.note, required this.fits});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(meal.name(languageCode)),
        if (note != null)
          Text(
            note!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: fits ? colorScheme.onSurfaceVariant : colorScheme.error,
                ),
          ),
      ],
    );
  }
}
