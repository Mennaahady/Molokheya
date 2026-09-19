import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/locale_controller.dart';
import '../../core/subscription/subscription_config.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/entitlement.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/molokheya_logo.dart';
import '../../widgets/molokheya_plus_icon.dart' show GoldPlusBadge;
import '../../widgets/textured_scaffold.dart';

const String _appVersion = '0.1.0';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeControllerProvider) ?? const Locale('en');
    final user = ref.watch(currentUserProvider).valueOrNull;

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _CurrentPlanCard(),
          const SizedBox(height: 32),
          Text(l10n.languageSectionTitle, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'ar', label: Text(l10n.languageArabic)),
              ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
            ],
            selected: {locale.languageCode},
            onSelectionChanged: (selection) => ref
                .read(localeControllerProvider.notifier)
                .setLocale(Locale(selection.first)),
          ),
          const SizedBox(height: 32),
          if (user != null) ...[
            Text(
              l10n.settingsSignedInAs(user.email ?? user.uid),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.logout),
              label: Text(l10n.settingsSignOut),
              onPressed: () => ref.read(authServiceProvider).signOut(),
            ),
            const SizedBox(height: 32),
          ],
          Text(l10n.aboutSectionTitle, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Text(l10n.aboutBody, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Text(l10n.aboutBodyPremium, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Text(
            l10n.aboutBodyPrivacy,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Text(
            '${l10n.appTitle} · v$_appVersion',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The "current plan" card at the very top of Settings — the one place the
/// user can always see, at a glance, whether they're on Molokheya (free)
/// or Molokheya+ (premium), and reach the upgrade/manage flow from there.
/// Reads [entitlementProvider] directly, so it updates the instant a
/// purchase, restore, renewal, or expiration changes the cached entitlement.
class _CurrentPlanCard extends ConsumerWidget {
  const _CurrentPlanCard();

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> _openManageSubscription(BuildContext context) async {
    final url = kIsWeb
        ? SubscriptionConfig.googlePlaySubscriptionsUrl
        : (Platform.isIOS
            ? SubscriptionConfig.appStoreSubscriptionsUrl
            : SubscriptionConfig.googlePlaySubscriptionsUrl);
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final entitlement = ref.watch(entitlementProvider);
    final isPremium = ref.watch(isPremiumProvider);

    return Card(
      color: isPremium ? AppTheme.primaryGreen.withValues(alpha: 0.08) : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const MolokheyaLogo(size: 24),
                const SizedBox(width: 8),
                Text(
                  isPremium ? l10n.currentPlanPremiumTitle : l10n.currentPlanFreeTitle,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (isPremium) ...[
                  const SizedBox(width: 6),
                  const GoldPlusBadge(size: 18),
                ],
              ],
            ),
            if (!isPremium)
              Text(
                l10n.currentPlanFreeSubtitle,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            const SizedBox(height: 12),
            if (isPremium) ...[
              Row(
                children: [
                  const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 18),
                  const SizedBox(width: 6),
                  Text(l10n.activeSubscriptionLabel),
                  const SizedBox(width: 10),
                  if (entitlement.billingPeriod != null)
                    Text(
                      entitlement.billingPeriod == BillingPeriod.yearly ? l10n.planYearlyLabel : l10n.planMonthlyLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              if (entitlement.expiresAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.renewalDateLabel(_formatDate(entitlement.expiresAt!)),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => ref.read(subscriptionServiceProvider).restorePurchases(),
                      child: Text(l10n.restorePurchasesCta),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _openManageSubscription(context),
                      child: Text(l10n.manageSubscriptionCta),
                    ),
                  ),
                ],
              ),
            ] else
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton(
                  onPressed: () => context.go('/subscription'),
                  child: Text(l10n.upgradeCta),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
