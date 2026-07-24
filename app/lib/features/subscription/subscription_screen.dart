import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/subscription/subscription_config.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/promo_code_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/molokheya_logo.dart';
import '../../widgets/premium_badge.dart';
import '../../widgets/textured_scaffold.dart';

/// The dedicated Molokheya+ page — hero, benefits, plan picker with live
/// store pricing, restore purchases, legal links, FAQ, and a feature
/// comparison table. Purchase logic itself lives entirely in
/// [SubscriptionService]; this screen only calls it and reflects state.
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  BillingPeriodChoice _selected = BillingPeriodChoice.yearly;
  bool _busy = false;

  Future<void> _openLink(String url) async {
    final l10n = AppLocalizations.of(context)!;
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.linkNotAvailableYet)));
      return;
    }
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _subscribe() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final service = ref.read(subscriptionServiceProvider);
      if (_selected == BillingPeriodChoice.monthly) {
        await service.buyMonthly();
      } else {
        await service.buyYearly();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.purchaseErrorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startFreeTrial() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final claimed = await ref.read(subscriptionServiceProvider).startFreeTrial();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(claimed ? l10n.freeTrialSuccess : l10n.freeTrialError)),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.freeTrialError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await ref.read(subscriptionServiceProvider).restorePurchases();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.restorePurchasesSuccess)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.purchaseErrorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final productsAsync = ref.watch(subscriptionProductsProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final hasClaimedTrial = ref.watch(hasClaimedFreeTrialProvider).valueOrNull ?? true;

    // Fires on every path that grants premium (a store purchase completing
    // asynchronously via the purchase stream, the free trial, or a promo
    // code) — not just the button the user happened to tap. A returning
    // subscriber who already has a profile (e.g. restoring on a new
    // device) isn't redirected; there's nothing to set up for them.
    ref.listen<bool>(isPremiumProvider, (previous, next) {
      if (previous == true || next != true) return;
      final hasProfile = ref.read(nutritionProfileProvider).valueOrNull != null;
      if (hasProfile) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.push('/nutrition-profile');
      });
    });

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.subscriptionScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HeroSection(l10n: l10n),
          const SizedBox(height: 24),
          _BenefitsSection(l10n: l10n),
          const SizedBox(height: 24),
          if (!isPremium && !hasClaimedTrial) ...[
            _FreeTrialCard(l10n: l10n, busy: _busy, onStart: _startFreeTrial),
            const SizedBox(height: 24),
          ],
          if (isPremium)
            Card(
              color: AppTheme.primaryGreen.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const MolokheyaLogo(size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${l10n.currentPlanPremiumTitle} · ${l10n.currentPlanPremiumSubtitle}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            productsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Text(error.toString()),
              data: (products) => _PlanPickerSection(
                l10n: l10n,
                products: products,
                selected: _selected,
                onSelect: (choice) => setState(() => _selected = choice),
                busy: _busy,
                onSubscribe: _subscribe,
              ),
            ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _busy ? null : _restore,
              child: Text(l10n.restorePurchasesCta),
            ),
          ),
          const SizedBox(height: 12),
          const _PromoCodeSection(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => _openLink(SubscriptionConfig.termsOfServiceUrl),
                child: Text(l10n.termsOfServiceLabel),
              ),
              const Text('·'),
              TextButton(
                onPressed: () => _openLink(SubscriptionConfig.privacyPolicyUrl),
                child: Text(l10n.privacyPolicyLabel),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _ComparisonSection(l10n: l10n),
          const SizedBox(height: 24),
          _FaqSection(l10n: l10n),
        ],
      ),
    );
  }
}

enum BillingPeriodChoice { monthly, yearly }

class _HeroSection extends StatelessWidget {
  final AppLocalizations l10n;

  const _HeroSection({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryGreen, AppTheme.darkColor],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const MolokheyaLogo(size: 56),
          ),
          const SizedBox(height: 12),
          const PremiumBadge(fontSize: 13),
          const SizedBox(height: 12),
          Text(
            l10n.subscriptionHeroTitle,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.subscriptionHeroTagline,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _BenefitsSection extends StatelessWidget {
  final AppLocalizations l10n;

  const _BenefitsSection({required this.l10n});

  @override
  Widget build(BuildContext context) {
    final benefits = [
      l10n.benefitNutritionProfile,
      l10n.benefitSmartRecommendations,
      l10n.benefitAllergyFiltering,
      l10n.benefitDashboardTracking,
      l10n.benefitFiltersSubstitutions,
      l10n.benefitFutureFeatures,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.subscriptionBenefitsTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final benefit in benefits)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(benefit)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The one-time free-trial offer — only ever shown to accounts that
/// haven't claimed it (see [hasClaimedFreeTrialProvider]) and aren't
/// already premium. Deliberately honest about what this is: a no-payment
/// preview that just expires, not a store-billed trial that auto-charges
/// afterward (see [SubscriptionService.startFreeTrial]).
class _FreeTrialCard extends StatelessWidget {
  final AppLocalizations l10n;
  final bool busy;
  final VoidCallback onStart;

  const _FreeTrialCard({required this.l10n, required this.busy, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.accentGold.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.freeTrialDescription,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: busy ? null : onStart,
                child: Text(l10n.freeTrialCta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanPickerSection extends StatelessWidget {
  final AppLocalizations l10n;
  final List<ProductDetails> products;
  final BillingPeriodChoice selected;
  final ValueChanged<BillingPeriodChoice> onSelect;
  final bool busy;
  final VoidCallback onSubscribe;

  const _PlanPickerSection({
    required this.l10n,
    required this.products,
    required this.selected,
    required this.onSelect,
    required this.busy,
    required this.onSubscribe,
  });

  ProductDetails? _find(String id) {
    final matches = products.where((p) => p.id == id);
    return matches.isEmpty ? null : matches.first;
  }

  int _savingsPercent(double monthlyPrice, double yearlyPrice) {
    final yearlyIfMonthly = monthlyPrice * 12;
    if (yearlyIfMonthly <= 0) return 0;
    final savings = 1 - (yearlyPrice / yearlyIfMonthly);
    return savings > 0 ? (savings * 100).round() : 0;
  }

  @override
  Widget build(BuildContext context) {
    final monthly = _find(SubscriptionConfig.monthlyProductId);
    final yearly = _find(SubscriptionConfig.yearlyProductId);

    // Live store prices are preferred whenever the product has actually
    // been queried back (e.g. once it's set up in Google Play Console /
    // App Store Connect); the configured reference price is only a
    // fallback so the paywall shows real numbers before that setup exists
    // instead of a blank dash — it's never used once a live price is
    // available.
    final monthlyPrice = monthly?.rawPrice ?? SubscriptionConfig.referenceMonthlyPriceEgp;
    final yearlyPrice = yearly?.rawPrice ?? SubscriptionConfig.referenceYearlyPriceEgp;
    final monthlyDisplay = monthly?.price ?? '${monthlyPrice.toStringAsFixed(0)} EGP';
    final yearlyDisplay = yearly?.price ?? '${yearlyPrice.toStringAsFixed(0)} EGP';
    final savings = _savingsPercent(monthlyPrice, yearlyPrice);

    return Column(
      children: [
        _PlanCard(
          title: l10n.planMonthlyLabel,
          price: monthlyDisplay,
          selected: selected == BillingPeriodChoice.monthly,
          onTap: () => onSelect(BillingPeriodChoice.monthly),
        ),
        const SizedBox(height: 12),
        _PlanCard(
          title: l10n.planYearlyLabel,
          price: yearlyDisplay,
          badge: savings > 0 ? l10n.planYearlySavings(savings) : null,
          selected: selected == BillingPeriodChoice.yearly,
          onTap: () => onSelect(BillingPeriodChoice.yearly),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: busy ? null : onSubscribe,
            child: Text(busy ? l10n.purchaseInProgress : l10n.subscribeCta),
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String? price;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.title,
    required this.price,
    this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? AppTheme.primaryGreen.withValues(alpha: 0.08) : colorScheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(
              color: selected ? AppTheme.primaryGreen : colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: selected ? AppTheme.primaryGreen : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (badge != null)
                      Text(
                        badge!,
                        style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
              Text(
                price ?? '—',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A collapsible "Have a promo code?" redemption field. Redeeming grants
/// or extends premium directly via [SubscriptionService.redeemPromoCode] —
/// see that method and [PromoCodeRepository] for why this doesn't change
/// what a real store purchase costs.
class _PromoCodeSection extends ConsumerStatefulWidget {
  const _PromoCodeSection();

  @override
  ConsumerState<_PromoCodeSection> createState() => _PromoCodeSectionState();
}

class _PromoCodeSectionState extends ConsumerState<_PromoCodeSection> {
  final _controller = TextEditingController();
  bool _expanded = false;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _messageFor(AppLocalizations l10n, PromoCodeRedemptionResult result, int? grantsDays) => switch (result) {
        PromoCodeRedemptionResult.success => l10n.promoCodeSuccess(grantsDays ?? 0),
        PromoCodeRedemptionResult.notFound => l10n.promoCodeNotFound,
        PromoCodeRedemptionResult.inactive => l10n.promoCodeInactive,
        PromoCodeRedemptionResult.expired => l10n.promoCodeExpired,
        PromoCodeRedemptionResult.limitReached => l10n.promoCodeLimitReached,
        PromoCodeRedemptionResult.alreadyRedeemed => l10n.promoCodeAlreadyRedeemed,
      };

  Future<void> _redeem() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _controller.text.trim();
    if (code.isEmpty) return;

    setState(() => _busy = true);
    try {
      final redemption = await ref.read(subscriptionServiceProvider).redeemPromoCode(code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_messageFor(l10n, redemption.result, redemption.grantsDays))),
      );
      if (redemption.result == PromoCodeRedemptionResult.success) {
        _controller.clear();
        setState(() => _expanded = false);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.promoCodeGenericError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (!_expanded) {
      return Center(
        child: TextButton(
          onPressed: () => setState(() => _expanded = true),
          child: Text(l10n.promoCodeSectionTitle),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(hintText: l10n.promoCodeHint),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.tonal(
          onPressed: _busy ? null : _redeem,
          child: Text(l10n.promoCodeRedeemCta),
        ),
      ],
    );
  }
}

class _ComparisonSection extends StatelessWidget {
  final AppLocalizations l10n;

  const _ComparisonSection({required this.l10n});

  @override
  Widget build(BuildContext context) {
    final freeRows = [
      l10n.compareRecipes,
      l10n.compareCategories,
      l10n.compareSearch,
      l10n.compareIngredientsDb,
      l10n.compareFavorites,
      l10n.compareShoppingList,
      l10n.compareBasicPlanner,
      l10n.compareBasicNutrition,
    ];
    final premiumRows = [
      l10n.comparePersonalizedProfile,
      l10n.compareDailyCalories,
      l10n.compareMacroTargets,
      l10n.compareSmartRecommendations,
      l10n.compareAllergyFiltering,
      l10n.compareWeeklyDashboard,
      l10n.compareMacroTracking,
      l10n.compareSubstitutions,
      l10n.compareAdvancedFilters,
      l10n.compareFutureFeatures,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.comparisonTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                const MolokheyaLogo(size: 18),
                const SizedBox(width: 6),
                Text(l10n.comparisonFreeTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            for (final row in freeRows) _compareRow(context, row),
            const SizedBox(height: 12),
            Row(
              children: [
                const MolokheyaLogo(size: 18),
                const SizedBox(width: 6),
                Text(l10n.comparisonPremiumTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            for (final row in premiumRows) _compareRow(context, row),
          ],
        ),
      ),
    );
  }

  Widget _compareRow(BuildContext context, String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            const Icon(Icons.check, size: 16, color: AppTheme.primaryGreen),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          ],
        ),
      );
}

class _FaqSection extends StatelessWidget {
  final AppLocalizations l10n;

  const _FaqSection({required this.l10n});

  @override
  Widget build(BuildContext context) {
    final entries = [
      (l10n.faqQ1, l10n.faqA1),
      (l10n.faqQ2, l10n.faqA2),
      (l10n.faqQ3, l10n.faqA3),
      (l10n.faqQ4, l10n.faqA4),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(l10n.faqTitle, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final entry in entries)
              ExpansionTile(
                title: Text(entry.$1),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(entry.$2)],
              ),
          ],
        ),
      ),
    );
  }
}
