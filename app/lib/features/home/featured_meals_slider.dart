import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/nutrition/meal_randomizer.dart';
import '../../core/nutrition/roulette_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;

/// A curated, fixed set of well-known dishes — used by
/// [home_recommendation_service.dart]'s discovery fallback, which wants a
/// small, stable "safe bet" list. Not used by this slider itself: every
/// circle here is a roulette pick, not a named dish.
const List<String> featuredMealIds = [
  'koshari',
  'molokhia_chicken',
  'ful_medames',
  'sayadeya',
  'taameya',
  'hawawshi',
  'salata_baladi',
  'shorbet_ads',
  'om_ali',
  'basbousa',
];

/// One dice circle per meal category — never a named dish. Every circle
/// looks identical (dice icon, white ring) except its color and label, and
/// what's actually behind it stays hidden until tapped.
class FeaturedMealsSlider extends StatelessWidget {
  final List<Meal> allMeals;
  final ValueChanged<Meal> onMealTap;

  /// The user's profile, or null when they never set one up. Passed in
  /// rather than watched here so the pick stays a pure function of its
  /// inputs and this widget stays a [StatelessWidget].
  final NutritionProfile? nutritionProfile;

  /// Injectable so a test can seed it and get a reproducible spin.
  final MealRandomizer randomizer;

  FeaturedMealsSlider({
    super.key,
    required this.allMeals,
    required this.onMealTap,
    this.nutritionProfile,
    MealRandomizer? randomizer,
  }) : randomizer = randomizer ?? MealRandomizer();

  void _revealRouletteMeal(BuildContext context, List<Meal> pool) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final meal = pickRouletteMeal(pool: pool, profile: nutritionProfile, randomizer: randomizer);

    // Every dish in this category breaks a restriction the user marked
    // strict. Saying so beats both a silent no-op and — far worse — a
    // "surprise" that is an allergen.
    if (meal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.surpriseNoMatchMessage)),
      );
      return;
    }

    final categoryColor = colorForMealCategory(meal.category);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: categoryColor.withValues(alpha: 0.15),
                child: Icon(iconForMealCategory(meal.category), size: 32, color: categoryColor),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.surpriseRevealTitle,
                style: Theme.of(dialogContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                meal.name(languageCode),
                textAlign: TextAlign.center,
                style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.greenText,
                    ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    onMealTap(meal);
                  },
                  child: Text(l10n.surpriseViewMealCta),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (allMeals.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final mealsByCategory = <MealCategory, List<Meal>>{
      for (final category in mealCategoryOrder)
        category: allMeals.where((m) => m.category == category).toList(),
    };
    final categories = mealCategoryOrder.where((c) => mealsByCategory[c]!.isNotEmpty).toList();

    const badgeWidth = 150.0;
    const separatorWidth = 14.0;
    const horizontalPadding = 8.0;
    final badges = [
      for (final category in categories)
        SizedBox(
          width: badgeWidth,
          child: _MealBadge(
            name: labelForMealCategory(l10n, category),
            color: colorForMealCategory(category),
            onTap: () => _revealRouletteMeal(context, mealsByCategory[category]!),
          ),
        ),
    ];
    final contentWidth =
        badges.length * badgeWidth + (badges.length - 1) * separatorWidth + horizontalPadding * 2;

    return SizedBox(
      // Extra vertical room beyond the badge's own content height: the
      // horizontal ListView's viewport clips to exactly this box
      // (Clip.hardEdge), so the hover/tap scale-up needs headroom here or
      // its top edge gets clipped by that boundary — see _MealBadge's
      // internal padding, which is sized to match.
      height: 214,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // When every circle fits on screen (common on wide/web layouts),
          // center the row instead of leaving it stuck to the left with
          // empty space on the right; only fall back to a scrollable list
          // when it genuinely doesn't fit (narrow phones).
          if (constraints.maxWidth >= contentWidth) {
            return Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < badges.length; i++) ...[
                    if (i > 0) const SizedBox(width: separatorWidth),
                    badges[i],
                  ],
                ],
              ),
            );
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
            itemCount: badges.length,
            separatorBuilder: (context, index) => const SizedBox(width: separatorWidth),
            itemBuilder: (context, index) => badges[index],
          );
        },
      ),
    );
  }
}

/// A colored dice circle for one meal category — grows slightly on hover
/// and spins on tap; [onTap] (opening the pick-reveal dialog) only fires
/// once the spin settles, so the reveal reads as a result of the spin.
class _MealBadge extends StatefulWidget {
  final String name;
  final Color color;
  final VoidCallback onTap;

  const _MealBadge({required this.name, required this.color, required this.onTap});

  @override
  State<_MealBadge> createState() => _MealBadgeState();
}

class _MealBadgeState extends State<_MealBadge> with SingleTickerProviderStateMixin {
  static const double _diameter = 128;

  late final AnimationController _spinController;
  bool _hovering = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_spinController.isAnimating) return;
    _spinController.forward(from: 0).then((_) {
      _spinController.reset();
      widget.onTap();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Padding(
          // Headroom for the hover/spin scale so it doesn't poke past the
          // slider's viewport clip — see the height comment where this
          // widget is laid out.
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: _hovering ? 1.1 : 1.0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: AnimatedBuilder(
                  animation: _spinController,
                  builder: (context, child) {
                    final angle = _spinController.value * 3 * 2 * math.pi;
                    final bounce = 1.0 + (math.sin(_spinController.value * math.pi) * 0.06);
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(angle)
                        ..scaleByDouble(bounce, bounce, bounce, 1.0),
                      child: child,
                    );
                  },
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: Ink(
                      width: _diameter,
                      height: _diameter,
                      // Tinted disc with a coloured dice, the treatment the
                      // marketing site uses for its feature icons. The old
                      // saturated fill made these the loudest thing on the
                      // screen. The dice stays: it is the roulette's action,
                      // not a picture of food, and it keeps this row
                      // distinct from the label-only Browse by Category
                      // pills below.
                      // Tinted disc with a coloured dice, the treatment the
                      // marketing site uses for its feature icons. Gold was
                      // tried here and reverted: solid gold was the only
                      // legible way to do it, and five gold discs were too
                      // much.
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.color.withValues(alpha: 0.16),
                        border: Border.all(
                          color: widget.color.withValues(alpha: 0.38),
                          width: 2,
                        ),
                      ),
                      child: InkResponse(
                        onTap: _handleTap,
                        customBorder: const CircleBorder(),
                        child: Icon(Icons.casino_outlined, color: widget.color, size: 44),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
