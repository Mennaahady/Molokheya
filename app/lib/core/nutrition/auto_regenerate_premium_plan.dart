import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/nutrition_plan_generation_context.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../subscription/subscription_service.dart';
import 'meal_rating_service.dart';
import 'personalized_weekly_plan_generator.dart';
import 'plan_kitchens.dart';

/// Keeps a premium user's auto-managed plan current without any manual
/// action: whenever this is watched (see [PlannerScreen]) and the saved
/// plan is stale — either the calendar week rolled over, or the profile
/// no longer matches the fingerprint the plan was generated from (see
/// [NutritionPlanGenerationContext]) — it regenerates from the profile and
/// saves. Idempotent by construction (both checks are what stop it from
/// re-running once the plan is already current), so watching it repeatedly
/// across rebuilds is safe. This is what makes a plan react correctly even
/// when the edit that changed it happened somewhere this provider wasn't
/// watched at the time — the staleness check is against the *stored*
/// plan's fingerprint, not against an in-memory "previous profile" that
/// might not exist anymore.
///
/// Free accounts, and premium accounts without a profile yet, are a no-op —
/// the Free planner stays entirely manual, exactly as it always has.
final autoRegeneratePremiumPlanProvider = FutureProvider<void>((ref) async {
  final isPremium = ref.watch(isPremiumProvider);
  if (!isPremium) return;

  // Both streams start in a loading state with no cached value on every cold
  // boot, and `.valueOrNull` can't tell that apart from "the doc genuinely
  // doesn't exist" — treating a still-loading stream as "no profile"/"no
  // plan" would regenerate (and overwrite!) a perfectly valid current-week
  // plan just because its first snapshot hadn't arrived yet. Waiting here
  // instead of racing ahead is what actually makes this idempotent: once the
  // real snapshot lands, `ref.watch` re-runs this with the real data.
  final profileAsync = ref.watch(nutritionProfileProvider);
  if (profileAsync.isLoading && !profileAsync.hasValue) return;
  final profile = profileAsync.valueOrNull;
  if (profile == null) return;

  final planAsync = ref.watch(weeklyPlanProvider);
  if (planAsync.isLoading && !planAsync.hasValue) return;
  final currentPlan = planAsync.valueOrNull;
  final weekId = currentWeekStartId();
  final isCurrentWeek = currentPlan != null && currentPlan.generatedWeekStart == weekId;
  final matchesProfile = currentPlan?.generationContext?.matches(profile) ?? false;
  if (isCurrentWeek && matchesProfile) return;

  // A plan somebody built by hand on the Free tier has no generation
  // context, and until 2026-09-23 that read as "stale", so the moment an
  // account went Plus and saved a profile, the week they had planned was
  // silently replaced. Upgrading must add, not erase: a hand-built plan
  // with meals in it is left alone, and the planner's regenerate button
  // is the explicit way to swap it for a generated one. An empty plan, or
  // one this generator produced earlier, still refreshes as before.
  final isHandBuilt = currentPlan != null &&
      currentPlan.generationContext == null &&
      currentPlan.plannedMealIds.isNotEmpty;
  if (isHandBuilt) return;

  final pool = buildPlanPool(
    egyptian: await ref.watch(mealsProvider.future),
    world: await ref.watch(worldMealsProvider.future),
    kitchens: ref.watch(planKitchensProvider),
    ratingWeights: ref.watch(mealRatingWeightsProvider),
  );
  final plan = generatePersonalizedWeeklyPlan(
    meals: pool.meals,
    profile: profile,
    mealRatingWeights: pool.weights,
  )
      .withGeneratedWeekStart(weekId)
      .withGenerationContext(NutritionPlanGenerationContext.fromProfile(profile));

  final uid = ref.read(currentUidProvider);
  await ref.read(planRepositoryProvider).save(uid, plan);
});
