import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/nutrition/auto_regenerate_premium_plan.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/brand_header_band.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/molokheya_logo.dart';
import '../../widgets/premium_guard.dart';
import '../../widgets/textured_scaffold.dart';
import 'eaten_today_card.dart';
import 'nutrition_summary_card.dart';
import 'progress_section.dart';

/// The Profile tab — only ever reachable once subscribed (see
/// ScaffoldWithNavBar), and [PremiumGuard] stays here regardless as a
/// second line of defense against a stale deep link. Before a profile
/// exists, this is just the setup CTA; once one exists, it's "about you":
/// the target summary, editing the profile, and progress tracking. The
/// actual meal plan lives on the Home tab now, not here — this screen
/// deliberately doesn't repeat it.
class NutritionHubScreen extends ConsumerWidget {
  const NutritionHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final profile = ref.watch(nutritionProfileProvider).valueOrNull;
    final progressEntries = ref.watch(progressEntriesProvider).valueOrNull ?? const [];
    // Still watched here (not just from Home) so a premium user who only
    // ever opens this tab still gets their plan auto-regenerated once a
    // new week starts or their profile changes.
    ref.watch(autoRegeneratePremiumPlanProvider);

    return TexturedScaffold(
      band: BrandHeaderBand(
        // Tighter than the default, which is sized for Home's greeting,
        // subtitle and search field. With only a title in it, that padding
        // left a tall empty green area above the heading.
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
        child: Text(
          l10n.nutritionHubTitle,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
        ),
      ),
      appBar: GradientAppBar(
        transparentBackground: true,
        flushBottom: true,
        title: Text(l10n.appTitle),
      ),
      // Subscriber-only screen, so it carries the Molokheya+ treatment.
      // PremiumGuard itself stays outside the wrap: a free user seeing the
      // upsell should see it in the normal light theme, not a dark screen
      // for a thing they do not have.
      body: PremiumGuard(
        featureTitle: l10n.nutritionHubTitle,
        child: profile == null
            ? const _EmptyProfileState()
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () => context.push('/nutrition-profile'),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(l10n.editProfileCta),
                    ),
                  ),
                  NutritionSummaryCard(profile: profile),
                  const SizedBox(height: 16),
                  EatenTodayCard(profile: profile),
                  const SizedBox(height: 16),
                  ProgressSection(profile: profile, entries: progressEntries),
                ],
              ),
      ),
    );
  }
}

/// The first thing a brand-new subscriber sees on this tab, before they've
/// set anything up — a real page, not a single spare row: an icon, a
/// headline, a short explanation of what's about to happen, and one big,
/// impossible-to-miss button, all centered rather than left-aligned at the
/// top.
class _EmptyProfileState extends StatelessWidget {
  const _EmptyProfileState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.accentGold.withValues(alpha: 0.15),
              ),
              child: const MolokheyaLogo(size: 72, shadowed: true),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.nutritionNoProfileTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.nutritionNoProfileBody,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
                onPressed: () => context.push('/nutrition-profile'),
                child: Text(l10n.nutritionCreateCta, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
