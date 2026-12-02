import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/budget/weekly_plan_cost_calculator.dart';
import '../../core/router/push_once.dart';
import '../../core/search/meal_search.dart';
import '../../core/services/home_meal_selection.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ingredient.dart';
import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';
import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/cost_figure.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_card.dart';
import '../../widgets/meta_line.dart';
import '../../widgets/molokheya_plus_icon.dart' show GoldPlusBadge;
import '../../widgets/shop_front.dart';
import '../../widgets/textured_scaffold.dart';
import 'home_hero_section.dart';
import '../planner/fill_week.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _handledSurprise;
  bool _shownReadyBanner = false;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _handleArrival(BuildContext context) {
    final route = GoRouterState.of(context);
    final token = route.uri.queryParameters['surprise'];
    if (token != null && token != _handledSurprise) {
      _handledSurprise = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.pushOnce('/surprise?spin=${Uri.encodeQueryComponent(token)}');
        }
      });
    }
    final extra = route.extra;
    if (!_shownReadyBanner && extra is Map && extra['justGenerated'] == true) {
      _shownReadyBanner = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(AppLocalizations.of(context)!.planReadyTitle)));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    _handleArrival(context);
    final l10n = AppLocalizations.of(context)!;
    final premium = ref.watch(isPremiumProvider);
    final catalog = ref.watch(mealsProvider);
    return TexturedScaffold(
      appBar: GradientAppBar(
          title: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(l10n.appTitle),
        if (premium) ...[
          const SizedBox(width: 4),
          const GoldPlusBadge(size: 16)
        ],
      ])),
      body: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(l10n.dataLoadError)),
        data: (meals) {
          final all = ref.watch(allMealsProvider).valueOrNull ?? meals;
          final byId = {for (final m in all) m.id: m};
          final plan =
              ref.watch(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
          final profileState = ref.watch(nutritionProfileProvider);
          final choice = profileState.asData == null
              ? null
              : chooseHomeMeal(
                  plan: plan,
                  meals: all,
                  suggestions: meals,
                  now: DateTime.now(),
                  profile: profileState.asData!.value);
          final cost = calculateWeeklyPlanCost(plan: plan, mealsById: byId);
          final count =
              plan.days.values.fold<int>(0, (sum, day) => sum + day.length);
          final query = _query.trim();
          final results = query.isEmpty
              ? const <Meal>[]
              : searchMeals(query: query, meals: all, ingredientsById: {
                  for (final i in ref.watch(ingredientsProvider).valueOrNull ??
                      const <Ingredient>[])
                    i.id: i
                });
          return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const HomeHeroSection(compact: true),
                const SizedBox(height: 12),
                TextField(
                    controller: _search,
                    decoration: InputDecoration(
                        hintText: l10n.searchMealsHint,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                key: const ValueKey('home-clear-search'),
                                tooltip: l10n.homeClearSearch,
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _search.clear();
                                  setState(() => _query = '');
                                })),
                    onChanged: (value) => setState(() => _query = value)),
                const SizedBox(height: 20),
                if (query.isNotEmpty) ...[
                  if (results.isEmpty) Text(l10n.noAnythingSearchResults),
                  for (final meal in results) ...[
                    MealCard(
                        meal: meal,
                        onTap: () => context.pushOnce('/meal/${meal.id}')),
                    const SizedBox(height: 12),
                  ],
                ] else ...[
                  if (choice != null)
                    ShopCard(
                        key: const ValueKey('home-today-meal'),
                        child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      choice.planned
                                          ? l10n.homeTodayMealTitle
                                          : l10n.homeMealIdeaTitle,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                              color: AppTheme.greenText)),
                                  const SizedBox(height: 8),
                                  Text(choice.meal.name(l10n.localeName),
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall),
                                  const SizedBox(height: 8),
                                  Text(metaLine([
                                    l10n.prepTimeMinutes(
                                        choice.meal.prepTimeMin),
                                    l10n.cookTimeMinutes(
                                        choice.meal.cookTimeMin)
                                  ])),
                                  if (choice.meal.costPerServing != null) ...[
                                    const SizedBox(height: 8),
                                    CostFigure(
                                        egp: choice.meal.costPerServing!.egp,
                                        layout: CostFigureLayout.inline,
                                        caption:
                                            l10n.costPerServingShortCaption),
                                  ],
                                  const SizedBox(height: 16),
                                  FilledButton(
                                      style: FilledButton.styleFrom(
                                          backgroundColor: AppTheme.accentGold,
                                          foregroundColor: AppTheme.darkColor),
                                      onPressed: () => context
                                          .pushOnce('/meal/${choice.meal.id}'),
                                      child: Text(l10n.viewFullRecipeCta)),
                                ])))
                  else
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: profileState.isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : Text(profileState.hasError
                                ? l10n.dataLoadError
                                : l10n.homeNoMealIdea)),
                  const SizedBox(height: 20),
                  LayoutBuilder(builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 320 ||
                        MediaQuery.textScalerOf(context).scale(16) > 22;
                    final width = stacked
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2;
                    return Wrap(
                        key: const ValueKey('home-shortcuts'),
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                              width: width,
                              child: OutlinedButton.icon(
                                  icon: const Icon(Icons.casino_outlined),
                                  onPressed: meals.isEmpty
                                      ? null
                                      : () => context.pushOnce('/surprise'),
                                  label: Text(l10n.rouletteSpinCta))),
                          SizedBox(
                              width: width,
                              child: OutlinedButton.icon(
                                  icon: const Icon(Icons.kitchen_outlined),
                                  onPressed: () =>
                                      context.pushOnce('/what-can-i-cook'),
                                  label: Text(l10n.whatCanICookTitle))),
                        ]);
                  }),
                  const SizedBox(height: 16),
                  ListTile(
                      key: const ValueKey('home-week-summary'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_view_week_outlined),
                      title: Text(l10n.yourWeekTitle),
                      subtitle: Text(count == 0
                          ? l10n.yourWeekPlanCta
                          : [
                              l10n.homePlannedMeals(count),
                              if (!cost.isEmpty && cost.pricedMealCount > 0)
                                cost.isComplete
                                    ? l10n.homeWeekCostLine(
                                        formatCostEgp(l10n, cost.totalEgp)
                                            .replaceAll(' ', ' '))
                                    : l10n.homeWeekCostPartial(
                                        formatCostEgp(l10n, cost.totalEgp)
                                            .replaceAll(' ', ' '))
                            ].join('\n')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/planner')),
                  // An empty week on a free account: fill it right here, so
                  // the first thing a new person gets is a planned week with
                  // prices, not a blank page. Plus builds its own week.
                  if (count == 0 && !premium) ...[
                    const SizedBox(height: 8),
                    const FillMyWeekCard(source: 'home', compact: true),
                  ],
                  const Divider(height: 24),
                  ListTile(
                      key: const ValueKey('home-explore'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.explore_outlined),
                      title: Text(l10n.homeExploreMeals),
                      subtitle: Text(l10n.homeExploreSubtitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushOnce('/explore')),
                ],
              ]);
        },
      ),
    );
  }
}
