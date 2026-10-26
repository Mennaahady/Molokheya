import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/nutrition/meal_randomizer.dart';
import '../../core/nutrition/meal_rating_service.dart';
import '../../core/nutrition/roulette_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/cooked_meal_entry.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/repositories/cooked_meal_repository.dart';
import '../../data/repositories/favorites_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cost_figure.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;
import '../../widgets/meta_line.dart';

/// The price caps offered by the budget chip. Round numbers a shopper
/// already thinks in rather than a slider: cost is the strongest hook in
/// this market, and three taps beat typing on a phone.
// Per serving, which is also what the label says now. The catalogue runs
// from 3 to 113 EGP a serving with a median of 16, so these sit at roughly
// the 45th, 65th, 90th and 99th percentiles: each step lets in a real
// tranche of dishes rather than crowding three caps into one band. The
// old 20/40/60 read as "too tight" next to a plan that quotes 4-serving
// totals of 33-112 (reported 2026-09-23).
const List<double> rouletteBudgetCapsEgp = [15, 30, 50, 80];

// PopupMenuButton treats a null selection as a cancel and never calls
// onSelected for it, so "any price" could be chosen but never *returned
// to* once a cap was set. A non-null stand-in fixes that; it is mapped
// back to null at the boundary.
const double _anyPriceSentinel = -1;

/// The Food Roulette: one action that answers "what do I cook tonight".
///
/// It used to be five large pale-green discs in a horizontal scroller, one
/// per category, each with the same dice glyph and a label. That is a
/// 2000s badge-row: the discs were doing the work of buttons while
/// pretending to be objects, and with every category accent currently set
/// to the same green they were not even distinguishable by colour. Now
/// there is a single confident action and the category is a compact
/// secondary control, which is the shape the decision actually has — you
/// want dinner, not a category.
class FoodRouletteSection extends ConsumerStatefulWidget {
  final List<Meal> allMeals;
  final ValueChanged<Meal> onMealTap;

  /// The user's profile, or null when they never set one up. Passed in
  /// rather than watched here because `home_screen` already watches it a
  /// few lines above for the plan card.
  final NutritionProfile? nutritionProfile;

  /// Injectable so a test can seed it and get a reproducible spin.
  final MealRandomizer randomizer;

  /// Set when the person arrived by tapping the "hungry and no idea what to
  /// cook?" reminder. A new value starts one spin, once the cooked history
  /// has loaded. A token rather than a flag so tapping the reminder on a
  /// second day spins again even though the page is already showing.
  final String? autoSpinToken;

  FoodRouletteSection({
    super.key,
    required this.allMeals,
    required this.onMealTap,
    this.nutritionProfile,
    this.autoSpinToken,
    MealRandomizer? randomizer,
  }) : randomizer = randomizer ?? MealRandomizer();

  @override
  ConsumerState<FoodRouletteSection> createState() => _FoodRouletteSectionState();
}

class _FoodRouletteSectionState extends ConsumerState<FoodRouletteSection> {
  /// Null means "Anything", which is the default on purpose: the whole
  /// point is to not make the user choose first.
  MealCategory? _category;
  double? _maxCostEgp;

  /// The last auto-spin token that has already been acted on.
  String? _handledAutoSpinToken;

  List<Meal> get _pool => _category == null
      ? widget.allMeals
      : widget.allMeals.where((m) => m.category == _category).toList();

  /// The user's history, as of the last build.
  ///
  /// Watched in [build] and kept here rather than read at the moment of
  /// the spin. A `ref.read` of a StreamProvider that nothing is watching
  /// comes back `AsyncLoading`, because the read itself does not subscribe
  /// and the stream has not emitted yet. That silently meant "never cooked
  /// anything, no favourites" on the first spin: no recency filter, no
  /// weighting, and a reveal that told everyone they had never made the
  /// dish before. Watching keeps a live subscription, so by the time
  /// anyone taps, the data is actually here.
  List<CookedMealEntry> _cookedEntries = const [];
  Set<String> _favoriteIds = const {};
  Map<String, double> _ratingWeights = const {};

  RoulettePick? _pick() => pickRouletteMeal(
        pool: _pool,
        profile: widget.nutritionProfile,
        randomizer: widget.randomizer,
        cookedEntries: _cookedEntries,
        favoriteIds: _favoriteIds,
        ratingWeights: _ratingWeights,
        maxCostEgp: _maxCostEgp,
      );

  void _spin() {
    final l10n = AppLocalizations.of(context)!;
    final pick = _pick();

    if (pick == null) {
      // Nothing to spin. Which promise came up short decides the wording:
      // a cap the user just set is the likelier culprit and the easier
      // thing for them to change, so it is named.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _maxCostEgp == null
                ? l10n.surpriseNoMatchMessage
                : l10n.rouletteNoMatchForBudget(formatCostEgp(l10n, _maxCostEgp!)),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _RevealSheet(
        firstPick: pick,
        // Names to riffle through while the pick settles. The pool, not
        // the whole catalogue, so what flashes past is plausibly what you
        // are about to get.
        shuffleNames: _pool,
        onSpinAgain: _pick,
        onCook: (meal) {
          Navigator.of(sheetContext).pop();
          widget.onMealTap(meal);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.allMeals.isEmpty) return const SizedBox.shrink();

    final cookedAsync = ref.watch(cookedMealsProvider);
    _cookedEntries = cookedAsync.valueOrNull ?? const [];

    // Wait for the history before spinning: a spin before it arrives has no
    // recency filter and tells everyone they have never cooked the dish.
    final token = widget.autoSpinToken;
    if (token != null && token != _handledAutoSpinToken && !cookedAsync.isLoading) {
      _handledAutoSpinToken = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _spin();
      });
    }

    _favoriteIds = ref.watch(favoritesProvider).valueOrNull ?? const {};
    _ratingWeights = ref.watch(mealRatingWeightsProvider);

    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _SpinButton(label: l10n.rouletteSpinCta, onPressed: _spin),
        ),
        const SizedBox(height: 14),
        // The secondary controls scroll edge to edge rather than sitting
        // inside the 20pt gutter, so at 375 the row reads as continuing
        // off-screen instead of stopping short of the margin.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              // Price leads, because at 375 only about three chips fit
              // before the row runs off the edge and cost is the filter
              // this market actually reaches for. Behind the categories it
              // sat off-screen and effectively did not exist.
              _BudgetChip(
                maxCostEgp: _maxCostEgp,
                onChanged: (cap) => setState(() => _maxCostEgp = cap),
              ),
              // A rule rather than more spacing: price and category are
              // different axes, and without it the price chip reads as a
              // sixth category.
              Container(
                width: 1,
                height: 22,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              _FilterChip(
                label: l10n.rouletteAnyCategory,
                selected: _category == null,
                onTap: () => setState(() => _category = null),
              ),
              for (final category in mealCategoryOrder)
                if (widget.allMeals.any((m) => m.category == category)) ...[
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: labelForMealCategory(l10n, category),
                    selected: _category == category,
                    onTap: () => setState(() => _category = category),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The one confident action. A wide filled button rather than a disc: it
/// is a button, and dressing it as an object was most of what made the old
/// row look dated.
class _SpinButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;

  const _SpinButton({required this.label, required this.onPressed});

  @override
  State<_SpinButton> createState() => _SpinButtonState();
}

class _SpinButtonState extends State<_SpinButton> with SingleTickerProviderStateMixin {
  late final AnimationController _dice = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void dispose() {
    _dice.dispose();
    super.dispose();
  }

  void _handleTap() {
    // The dice tumbles on the button and the sheet opens straight away.
    // The old widget made the reveal wait 900ms for a spin to finish,
    // which is a long time to stare at a disc; the settling motion now
    // happens on the dish name inside the sheet, where it means something.
    _dice.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: _handleTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            gradient: const LinearGradient(
              colors: [AppTheme.primaryGreen, AppTheme.secondaryGreen],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGreen.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _dice,
                  builder: (context, child) => Transform.rotate(
                    angle: Curves.easeOutBack.transform(_dice.value) * 2 * math.pi,
                    child: child,
                  ),
                  child: const Icon(Icons.casino_outlined, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: selected ? AppTheme.primaryGreen : colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Surprise me, but under X." Gold when set, which is the one place this
/// row uses the accent: a price cap is the one filter worth noticing from
/// across the screen.
class _BudgetChip extends StatelessWidget {
  final double? maxCostEgp;
  final ValueChanged<double?> onChanged;

  const _BudgetChip({required this.maxCostEgp, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final active = maxCostEgp != null;
    final label = active ? l10n.rouletteUnderPrice(formatCostEgp(l10n, maxCostEgp!)) : l10n.rouletteAnyPrice;

    return PopupMenuButton<double>(
      tooltip: l10n.rouletteBudgetTooltip,
      initialValue: maxCostEgp ?? _anyPriceSentinel,
      onSelected: (value) => onChanged(value == _anyPriceSentinel ? null : value),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) => [
        PopupMenuItem<double>(value: _anyPriceSentinel, child: Text(l10n.rouletteAnyPrice)),
        for (final cap in rouletteBudgetCapsEgp)
          PopupMenuItem<double>(
            value: cap,
            child: Text(l10n.rouletteUnderPrice(formatCostEgp(l10n, cap))),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
        decoration: BoxDecoration(
          color: active
              ? AppTheme.accentGold.withValues(alpha: 0.28)
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppTheme.darkColor : colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down,
              size: 20,
              color: active ? AppTheme.darkColor : colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// The reveal: a bottom sheet that riffles through dish names and settles
/// on one, then says why.
///
/// A sheet rather than the old `showDialog`, and the delight is in the
/// motion rather than in a large static dice glyph. The reason line is the
/// point of the whole screen: it is what turns "here is a random dish"
/// into "here is a dish, and here is why it is the right one tonight".
class _RevealSheet extends StatefulWidget {
  final RoulettePick firstPick;
  final List<Meal> shuffleNames;
  final RoulettePick? Function() onSpinAgain;
  final ValueChanged<Meal> onCook;

  const _RevealSheet({
    required this.firstPick,
    required this.shuffleNames,
    required this.onSpinAgain,
    required this.onCook,
  });

  @override
  State<_RevealSheet> createState() => _RevealSheetState();
}

class _RevealSheetState extends State<_RevealSheet> with SingleTickerProviderStateMixin {
  /// The shuffle occupies the first stretch and the result fades in over
  /// the rest, so one controller drives both halves of the reveal.
  static const double _settlePoint = 0.78;
  static const int _shuffleSteps = 16;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );

  late RoulettePick _pick = widget.firstPick;
  late List<String> _names;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final languageCode = Localizations.localeOf(context).languageCode;
    _names = [for (final meal in widget.shuffleNames) meal.name(languageCode)]..shuffle();
    if (_controller.status == AnimationStatus.dismissed) _start();
  }

  void _start() {
    // Someone who has asked for less motion gets the answer, not the
    // performance.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _spinAgain() {
    final next = widget.onSpinAgain();
    // The pool has not changed since the sheet opened, so this only comes
    // back null in the race where the cooked-meals stream just pushed an
    // update. Keeping the current pick beats blanking the sheet.
    if (next == null) return;
    setState(() => _pick = next);
    _start();
  }

  /// The name shown mid-shuffle. It decelerates because the step index is
  /// read off an eased curve, so the last few names hold longer and the
  /// pick looks like it landed rather than stopped.
  String _shufflingName(double value) {
    if (_names.isEmpty) return '';
    final progress = (value / _settlePoint).clamp(0.0, 1.0);
    final step = (Curves.easeOutCubic.transform(progress) * _shuffleSteps).floor();
    return _names[step % _names.length];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final meal = _pick.meal;
    final categoryColor = colorForMealCategory(meal.category);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final settled = _controller.value >= _settlePoint;
            final revealed =
                ((_controller.value - _settlePoint) / (1 - _settlePoint)).clamp(0.0, 1.0);

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(iconForMealCategory(meal.category), size: 16, color: categoryColor),
                    const SizedBox(width: 6),
                    Text(
                      settled ? l10n.surpriseRevealTitle : l10n.rouletteSpinningLabel,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // The name is the hero and the only thing moving. No
                // picture of the dish: three runs at generated food
                // imagery have been abandoned here, and empty space with
                // good type is the deliberate answer until real
                // photographs arrive.
                SizedBox(
                  height: 76,
                  child: Center(
                    child: Text(
                      settled ? meal.name(languageCode) : _shufflingName(_controller.value),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: settled ? AppTheme.greenText : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Everything below the name belongs to the settled pick,
                // so it fades and lifts in together once the name lands.
                Opacity(
                  opacity: revealed,
                  child: Transform.translate(
                    offset: Offset(0, (1 - revealed) * 10),
                    child: child,
                  ),
                ),
              ],
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_pick.reason != null) ...[
                _ReasonPill(reason: _pick.reason!),
                const SizedBox(height: 14),
              ],
              Text(
                metaLine([
                  l10n.prepTimeMinutes(meal.prepTimeMin),
                  l10n.cookTimeMinutes(meal.cookTimeMin),
                ]),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (meal.costPerServing != null) ...[
                const SizedBox(height: 8),
                // Centred with the rest of the sheet. The inline layout
                // builds a min-width Row, which otherwise sits against the
                // leading edge and reads as a stray line.
                Center(
                  child: CostFigure(
                    egp: meal.costPerServing!.egp,
                    layout: CostFigureLayout.inline,
                    sticker: true,
                    caption: l10n.costPerServingShortCaption,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () => widget.onCook(meal),
                child: Text(l10n.surpriseViewMealCta),
              ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _spinAgain,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10n.rouletteSpinAgainCta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The reason to accept this pick, phrased here rather than in the picker
/// so each language builds its own sentence.
class _ReasonPill extends StatelessWidget {
  final RouletteReason reason;

  const _ReasonPill({required this.reason});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final (IconData icon, String text) = switch (reason.kind) {
      RouletteReasonKind.neverCooked => (
          Icons.auto_awesome_outlined,
          l10n.rouletteReasonNeverCooked,
        ),
      // weeks is always 3 or more (the recency window is 21 days), and
      // stars is always 4 or 5, so neither line ever needs a singular
      // form. Widen either threshold and the copy needs a plural.
      RouletteReasonKind.notCookedInAWhile => (
          Icons.history_outlined,
          l10n.rouletteReasonNotCookedInAWhile(reason.weeks ?? 0),
        ),
      RouletteReasonKind.ratedHighly => (
          Icons.star_outline,
          l10n.rouletteReasonRatedHighly(reason.stars ?? 0),
        ),
      RouletteReasonKind.favorite => (
          Icons.favorite_outline,
          l10n.rouletteReasonFavorite,
        ),
      RouletteReasonKind.cheapPerServing => (
          Icons.savings_outlined,
          l10n.rouletteReasonCheap(formatCostEgp(l10n, reason.egp ?? 0)),
        ),
    };

    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppTheme.accentGold.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: AppTheme.darkColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppTheme.darkColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
