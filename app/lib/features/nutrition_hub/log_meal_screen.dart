import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/nutrition/dish_recognition.dart';
import '../../core/nutrition/eaten_nutrition_service.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/cooked_meal_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/plan_repository.dart' show currentUidProvider;
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cuisine_labels.dart';
import '../../widgets/format_nutrition_units.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/premium_guard.dart';
import '../../widgets/textured_scaffold.dart';
import '../../widgets/shop_front.dart';

/// Log a portion of a dish you ate: find the dish, choose how much, and the
/// calories shown and recorded are the ones the app already computed for it.
///
/// The photo button is a second way to find the dish and is hidden unless
/// [dishPhotoEnabledProvider] is on, which it is not in any shipped build.
/// Everything the photo would add (consent, the connected recognizer) is
/// described in docs/superpowers/specs/2026-10-23-dish-photo-design.md.
///
/// Reached only from the nutrition hub, and guarded again here so a stale deep
/// link by a free account lands on the upsell, as the hub itself does.
class LogMealScreen extends ConsumerStatefulWidget {
  const LogMealScreen({super.key});

  @override
  ConsumerState<LogMealScreen> createState() => _LogMealScreenState();
}

class _LogMealScreenState extends ConsumerState<LogMealScreen> {
  String _query = '';
  Meal? _selected;
  double _portion = 1;
  bool _recognizing = false;
  bool _recognizeFailed = false;
  List<Meal> _suggestions = const [];
  bool _saving = false;

  Future<void> _photo(Map<String, Meal> mealsById) async {
    final bytes = await ref.read(dishPhotoSourceProvider)();
    if (bytes == null || !mounted) return;

    setState(() {
      _recognizing = true;
      _recognizeFailed = false;
      _suggestions = const [];
    });
    try {
      final raw = await ref.read(dishRecognitionProvider).recognize(bytes);
      final matches = topDishMatches(raw, mealsById.keys.toSet());
      if (!mounted) return;
      setState(() {
        _recognizing = false;
        _recognizeFailed = matches.isEmpty;
        _suggestions = [for (final match in matches) mealsById[match.mealId]!];
      });
    } catch (_) {
      // No signal, a limit reached, or no recognizer connected: the same
      // outcome, and the search below is still right there.
      if (!mounted) return;
      setState(() {
        _recognizing = false;
        _recognizeFailed = true;
      });
    }
  }

  Future<void> _log(Meal meal) async {
    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    await ref.read(cookedMealRepositoryProvider).logEaten(ref.read(currentUidProvider), meal.id, _portion);
    messenger.showSnackBar(SnackBar(content: Text(l10n.logMealLogged)));
    if (router.canPop()) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    // Every kitchen, because what someone ate may be from any of them.
    final meals = ref.watch(allMealsProvider).valueOrNull ?? const <Meal>[];
    final mealsById = {for (final m in meals) m.id: m};
    final photoEnabled = ref.watch(dishPhotoEnabledProvider);
    final query = _query.trim().toLowerCase();
    final results = query.isEmpty
        ? const <Meal>[]
        : meals.where((m) => m.name(languageCode).toLowerCase().contains(query)).take(8).toList();

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.logMealTitle)),
      body: PremiumGuard(
        featureTitle: l10n.logMealTitle,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            if (photoEnabled) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(l10n.logMealCameraCta),
                onPressed: _recognizing ? null : () => _photo(mealsById),
              ),
              const SizedBox(height: 12),
              if (_recognizing)
                Row(
                  children: [
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l10n.logMealRecognizing)),
                  ],
                ),
              if (_recognizeFailed)
                Text(
                  l10n.logMealRecognizeFailed,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              if (_suggestions.isNotEmpty) ...[
                Text(l10n.logMealLooksLike, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                // Up to three, the most likely first, and always a plain list
                // to choose from: never a single confident answer, because the
                // person is the one who knows what is on the plate.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final meal in _suggestions)
                      ChoiceChip(
                        label: Text(meal.name(languageCode)),
                        selected: _selected?.id == meal.id,
                        onSelected: (_) => setState(() => _selected = meal),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
            ],
            TextField(
              decoration: InputDecoration(
                hintText: l10n.logMealSearchHint,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            if (query.isNotEmpty && results.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.noMealSearchResults, style: Theme.of(context).textTheme.bodyMedium),
              ),
            for (final meal in results)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(meal.name(languageCode)),
                subtitle: Text(
                  meal.cuisine == Cuisine.egyptian
                      ? labelForMealCategory(l10n, meal.category)
                      : '${flagForCuisine(meal.cuisine)}  ${labelForMealCategory(l10n, meal.category)}',
                ),
                selected: _selected?.id == meal.id,
                onTap: () => setState(() => _selected = meal),
              ),
            const SizedBox(height: 12),
            if (_selected == null)
              Text(
                l10n.logMealPickDishFirst,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              )
            else
              _PortionCard(
                meal: _selected!,
                languageCode: languageCode,
                portion: _portion,
                saving: _saving,
                onPortion: (value) => setState(() => _portion = value),
                onLog: () => _log(_selected!),
              ),
          ],
        ),
      ),
    );
  }
}

class _PortionCard extends StatelessWidget {
  final Meal meal;
  final String languageCode;
  final double portion;
  final bool saving;
  final ValueChanged<double> onPortion;
  final VoidCallback onLog;

  const _PortionCard({
    required this.meal,
    required this.languageCode,
    required this.portion,
    required this.saving,
    required this.onPortion,
    required this.onLog,
  });

  String _portionLabel(AppLocalizations l10n, double value) {
    if (value == 0.5) return l10n.logPortionHalf;
    if (value == 1.5) return l10n.logPortionOneAndHalf;
    if (value == 2) return l10n.logPortionTwo;
    return l10n.logPortionOne;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final nutrition = meal.nutritionPerServing;
    // A dish whose calories were never computed or are incomplete cannot be
    // logged honestly: it would add nothing to the day and look like it had.
    final hasCalories = nutrition != null && meal.nutritionDataComplete;

    return ShopCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(meal.name(languageCode), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(l10n.logMealPortionHeading, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in eatenPortionChoices)
                  ChoiceChip(
                    label: Text(_portionLabel(l10n, value)),
                    selected: portion == value,
                    onSelected: (_) => onPortion(value),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (hasCalories) ...[
              Text(
                formatKcal(l10n, (nutrition.calories * portion).round().toString()),
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                l10n.logMealCaloriesLabel,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (nutrition.servingSizeGrams > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.logMealServingWeight(formatGrams(l10n, nutrition.servingSizeGrams.round().toString())),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
            ] else
              Text(
                l10n.logMealNoCalorieData,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            const SizedBox(height: 14),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                onPressed: hasCalories && !saving ? onLog : null,
                child: Text(l10n.logMealConfirm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
