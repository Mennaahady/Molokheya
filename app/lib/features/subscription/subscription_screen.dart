import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/analytics/analytics.dart';
import '../../data/services/auth_service.dart';
import '../auth/guest_prompt.dart';
import 'invite_friends_card.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/subscription/code_unlocks.dart';
import '../../core/subscription/subscription_config.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/promo_code_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../data/services/billing_client.dart';
import '../../widgets/chalk.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/molokheya_logo.dart';
import '../../widgets/molokheya_plus_icon.dart' show GoldPlusBadge;
import '../../widgets/shop_front.dart';
import '../../widgets/textured_scaffold.dart';
import '../../core/router/push_once.dart';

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

  Future<void> _subscribe() async {
    final l10n = AppLocalizations.of(context)!;
    if (ref.read(isGuestProvider)) {
      // The buttons are hidden for a guest; this is the belt to those braces.
      openCreateAccount(context);
      return;
    }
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.purchaseErrorGeneric)));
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
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.restorePurchasesRequested)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.purchaseErrorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final verifying = ref.watch(billingVerificationBusyProvider);
    ref.listen<String?>(billingVerificationIssueProvider, (before, issue) {
      if (issue != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(issue == 'verification_pending'
                ? l10n.purchaseVerificationPending
                : l10n.purchaseErrorGeneric)));
      }
    });
    final productsAsync = ref.watch(subscriptionProductsProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final isGuest = ref.watch(isGuestProvider);
    if (!isPremium) {
      if (!ref.watch(isGuestProvider)) ref.watch(checkoutAccountTokenProvider);
    }

    // Fires on every path that grants premium (a store purchase completing
    // asynchronously via the purchase stream, or a promo code) — not just the button the user happened to tap. A returning
    // subscriber who already has a profile (e.g. restoring on a new
    // device) isn't redirected; there's nothing to set up for them.
    ref.listen<bool>(isPremiumProvider, (previous, next) {
      if (previous == true || next != true) return;
      final hasProfile = ref.read(nutritionProfileProvider).valueOrNull != null;
      if (hasProfile) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.pushOnce('/nutrition-profile');
      });
    });

    return TexturedScaffold(
      appBar: GradientAppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.appTitle),
            const SizedBox(width: 6),
            const GoldPlusBadge(size: 16),
          ],
        ),
      ),
      body: Column(children: [
        Expanded(
            child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (verifying) ...[
              const LinearProgressIndicator(),
              Text(l10n.purchaseVerifying),
              const SizedBox(height: 12),
            ],
            _HeroSection(l10n: l10n),
            const SizedBox(height: 24),
            _BenefitsSection(l10n: l10n),
            const SizedBox(height: 24),
            if (!isPremium && isGuest)
              GuestAccountCard(
                  reason: codeUnlocksAllowed
                      ? l10n.guestAccountRequiredPlus
                      : l10n.guestAccountRequiredPlusNoCode)
            else if (!isPremium) ...[
              productsAsync.when(
                loading: () => _PlanPickerSection(
                  l10n: l10n,
                  products: const [],
                  selected: _selected,
                  onSelect: (choice) => setState(() => _selected = choice),
                  busy: false,
                  loadingProducts: true,
                  onSubscribe: _subscribe,
                ),
                error: (error, stackTrace) => Column(children: [
                  Text(l10n.subscriptionLoadError),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(subscriptionProductsProvider),
                    child: Text(l10n.retryCta),
                  ),
                ]),
                data: (products) => _PlanPickerSection(
                  l10n: l10n,
                  products: products,
                  selected: _selected,
                  onSelect: (choice) => setState(() => _selected = choice),
                  busy: _busy || verifying,
                  onSubscribe: _subscribe,
                ),
              ),
              const SizedBox(height: 10),
              // App Store guideline 3.1.2: renewal and cancellation terms sit
              // with the price and the Subscribe button, not only behind the
              // Terms link further down.
              _RenewalNotice(l10n: l10n),
            ],
            if (!isGuest) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: (_busy || verifying) ? null : _restore,
                  child: Text(l10n.restorePurchasesCta),
                ),
              ),
              if (codeUnlocksAllowed) ...[
                const SizedBox(height: 12),
                const _PromoCodeSection(),
                const SizedBox(height: 12),
                const InviteFriendsCard(),
              ],
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () => context.pushOnce('/terms'),
                  child: Text(l10n.termsOfServiceLabel),
                ),
                const Text('·'),
                TextButton(
                  onPressed: () => context.pushOnce('/privacy'),
                  child: Text(l10n.privacyPolicyLabel),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _ComparisonSection(l10n: l10n),
            const SizedBox(height: 24),
            _FaqSection(l10n: l10n),
          ],
        )),
      ]),
    );
  }
}

enum BillingPeriodChoice { monthly, yearly }

/// The auto-renewal and cancellation terms, in the wording of the store the
/// purchase goes through. The web build has no purchase flow of its own and
/// reads as the Google Play wording, as the rest of this screen does.
class _RenewalNotice extends StatelessWidget {
  final AppLocalizations l10n;

  const _RenewalNotice({required this.l10n});

  @override
  Widget build(BuildContext context) {
    final onApple = !kIsWeb && Platform.isIOS;
    return Text(
      onApple
          ? l10n.subscriptionRenewalNoticeApple
          : l10n.subscriptionRenewalNoticeGoogle,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  final AppLocalizations l10n;

  const _HeroSection({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return SignBoardCard(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.only(right: 5, bottom: 5),
      child: Column(
        children: [
          const MolokheyaLogo(size: 64, shadowColor: AppTheme.accentGold),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ChalkText(
                  l10n.subscriptionHeroTitle,
                  chalk: AppTheme.chalkYellow,
                  style: const TextStyle(
                      fontSize: 32, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 6),
                const GoldPlusBadge(size: 26),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ChalkText(
            l10n.subscriptionHeroTagline,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15),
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

    return ShopCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.subscriptionBenefitsTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final benefit in benefits)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: AppTheme.primaryGreen, size: 20),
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

class _PlanPickerSection extends StatelessWidget {
  final AppLocalizations l10n;
  final List<ProductDetails> products;
  final BillingPeriodChoice selected;
  final ValueChanged<BillingPeriodChoice> onSelect;
  final bool busy;
  final VoidCallback onSubscribe;
  final bool loadingProducts;

  const _PlanPickerSection({
    required this.l10n,
    required this.products,
    required this.selected,
    required this.onSelect,
    required this.busy,
    required this.onSubscribe,
    this.loadingProducts = false,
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

    final l10n = AppLocalizations.of(context)!;
    final monthlyDisplay = loadingProducts
        ? '…'
        : monthly?.price ?? l10n.subscriptionOptionUnavailable;
    final yearlyDisplay = loadingProducts
        ? '…'
        : yearly?.price ?? l10n.subscriptionOptionUnavailable;
    final savings = monthly != null && yearly != null
        ? _savingsPercent(monthly.rawPrice, yearly.rawPrice)
        : 0;
    final selectedAvailable = selected == BillingPeriodChoice.monthly
        ? monthly != null
        : yearly != null;

    return Column(
      children: [
        _PlanCard(
          title: l10n.planMonthlyLabel,
          price: monthlyDisplay,
          selected: selected == BillingPeriodChoice.monthly,
          onTap: busy ? null : () => onSelect(BillingPeriodChoice.monthly),
        ),
        const SizedBox(height: 12),
        _PlanCard(
          title: l10n.planYearlyLabel,
          price: yearlyDisplay,
          badge: savings > 0 ? l10n.planYearlySavings(savings) : null,
          selected: selected == BillingPeriodChoice.yearly,
          onTap: busy ? null : () => onSelect(BillingPeriodChoice.yearly),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: busy || loadingProducts || !selectedAvailable
                ? null
                : onSubscribe,
            child: Text(busy
                ? l10n.purchasePreparingCheckout
                : loadingProducts
                    ? l10n.subscriptionPricesLoading
                    : l10n.subscribeCta),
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
  final VoidCallback? onTap;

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
      color: selected
          ? AppTheme.primaryGreen.withValues(alpha: 0.08)
          : colorScheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(
              color:
                  selected ? AppTheme.primaryGreen : colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected
                    ? AppTheme.primaryGreen
                    : colorScheme.onSurfaceVariant,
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
                        style: const TextStyle(
                            color: AppTheme.greenText,
                            fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
              Flexible(
                child: Text(
                  price ?? '—',
                  textAlign: TextAlign.end,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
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

  String _messageFor(AppLocalizations l10n, PromoCodeRedemptionResult result,
          int? grantsDays) =>
      switch (result) {
        PromoCodeRedemptionResult.success =>
          l10n.promoCodeSuccess(grantsDays ?? 0),
        PromoCodeRedemptionResult.notFound => l10n.promoCodeNotFound,
        PromoCodeRedemptionResult.inactive => l10n.promoCodeInactive,
        PromoCodeRedemptionResult.expired => l10n.promoCodeExpired,
        PromoCodeRedemptionResult.limitReached => l10n.promoCodeLimitReached,
        PromoCodeRedemptionResult.alreadyRedeemed =>
          l10n.promoCodeAlreadyRedeemed,
        PromoCodeRedemptionResult.promoActive => l10n.promoCodeAlreadyActive,
        PromoCodeRedemptionResult.notEligible => l10n.promoCodeNotEligible,
        PromoCodeRedemptionResult.referralOwn => l10n.promoCodeOwnInvite,
      };

  Future<void> _redeem() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _controller.text.trim();
    if (code.isEmpty) return;

    setState(() => _busy = true);
    try {
      final redemption =
          await ref.read(subscriptionServiceProvider).redeemPromoCode(code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                _messageFor(l10n, redemption.result, redemption.grantsDays))),
      );
      if (redemption.result == PromoCodeRedemptionResult.success) {
        ref.read(analyticsProvider).log(AnalyticsEvents.promoRedeemed);
        _controller.clear();
        setState(() => _expanded = false);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.promoCodeGenericError)));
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
      // "Basic nutrition information" used to close this list. Free users
      // see no nutrition at all: the recipe's section, the hub and the
      // profile are all behind PremiumGuard, and the Play listing was
      // corrected for the same claim on 2026-09-20. Found on a free-account
      // TestFlight pass, 2026-10-15.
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

    return ShopCard(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(l10n.comparisonTitle,
              style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(
            l10n.comparisonSubtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const MolokheyaLogo(size: 18),
                const SizedBox(width: 6),
                Text(l10n.comparisonFreeTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            for (final row in freeRows) _compareRow(context, row),
            const SizedBox(height: 12),
            Row(
              children: [
                const MolokheyaLogo(size: 18),
                const SizedBox(width: 6),
                Text(l10n.comparisonPremiumTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(width: 4),
                const GoldPlusBadge(size: 14),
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
            Expanded(
                child:
                    Text(label, style: Theme.of(context).textTheme.bodyMedium)),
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

    return ShopCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(l10n.faqTitle,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final entry in entries)
              ExpansionTile(
                title: Text(entry.$1,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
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
