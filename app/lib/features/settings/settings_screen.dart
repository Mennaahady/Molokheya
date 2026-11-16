import 'email_verification_card.dart';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/locale_controller.dart';
import '../../core/subscription/subscription_config.dart';
import '../../core/subscription/subscription_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/entitlement.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/services/auth_service.dart';
import '../auth/guest_prompt.dart';
import '../../data/services/billing_client.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/molokheya_logo.dart';
import '../../widgets/molokheya_plus_icon.dart' show GoldPlusBadge;
import '../../widgets/textured_scaffold.dart';
import 'plan_kitchens_section.dart';
import 'reminders_section.dart';
import '../../widgets/shop_front.dart';

/// The real version and build number, read from the running package.
///
/// This was a hardcoded '0.1.0' that nobody updated, so Settings claimed
/// 0.1.0 while Play served build 5. Getting the version from anywhere
/// other than the package itself guarantees it goes stale, and a version
/// string that lies is worse than none: it is the first thing anyone
/// checks when asking whether a tester actually got the new build.
final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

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
          Text(l10n.languageSectionTitle,
              style: Theme.of(context).textTheme.titleSmall),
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
          const RemindersSection(),
          const SizedBox(height: 32),
          const PlanKitchensSection(),
          if (user != null) ...[
            if (user.isAnonymous)
              const GuestAccountCard()
            else ...[
              EmailVerificationCard(verified: user.emailVerified),
              const SizedBox(height: 16),
              Text(
                l10n.settingsSignedInAs(user.email ?? user.uid),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.logout),
              label: Text(l10n.settingsSignOut),
              onPressed: () => user.isAnonymous
                  ? _confirmGuestSignOut(context, ref)
                  : ref.read(authServiceProvider).signOut(),
            ),
            const SizedBox(height: 12),
            // Play requires an in-app route to account deletion for any app
            // that lets you create an account, alongside a public web page
            // (landing/delete-account.html) for people who have uninstalled.
            TextButton.icon(
              icon: Icon(Icons.delete_outline,
                  size: 18, color: Theme.of(context).colorScheme.error),
              label: Text(
                l10n.settingsDeleteAccount,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onPressed: () => _confirmDeleteAccount(context, ref),
            ),
            const SizedBox(height: 32),
          ],
          Text(l10n.aboutSectionTitle,
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Text(l10n.aboutBody, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Text(l10n.aboutBodyPremium,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Text(
            l10n.aboutBodyPrivacy,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Text(
            '${l10n.appTitle} · v${ref.watch(appVersionProvider).valueOrNull ?? ''}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  /// Confirmation for an irreversible action, gated on typing the word
  /// rather than on a second tap. A plain "are you sure" dialog is one
  /// mis-tap away from erasing someone's weight history.
  /// A guest's plan lives only on this phone, so leaving means losing it.
  Future<void> _confirmGuestSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.guestSignOutWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(MaterialLocalizations.of(dialogContext).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsSignOut),
          ),
        ],
      ),
    );
    if (leave == true) await ref.read(authServiceProvider).signOut();
  }

  Future<void> _confirmDeleteAccount(
      BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final matches = controller.text.trim().toUpperCase() ==
              l10n.deleteAccountConfirmWord;
          return AlertDialog(
            // Body text plus a field; with the keyboard up on a small phone
            // that is taller than the space left, same shape as the
            // progress dialog overflow.
            scrollable: true,
            title: Text(l10n.deleteAccountTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.deleteAccountBody),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.deleteAccountConfirmHint,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                ),
                onPressed: matches
                    ? () => Navigator.of(dialogContext).pop(true)
                    : null,
                child: Text(l10n.deleteAccountCta),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final auth = ref.read(authServiceProvider);
      final billing = ref.read(billingClientProvider);
      final uid = auth.currentUid;
      // Read before the user goes: the billing server needs it afterwards.
      final idToken = await auth.currentIdToken();
      // Data first, then the account: once the auth user is gone the
      // security rules stop matching and the documents are unreachable.
      await ref.read(firestoreServiceProvider).deleteAllUserData(uid);
      await auth.deleteAccount();
      // Private billing records are server-only, so the server removes them.
      // The account is already gone, so a failure here must not read as one;
      // the call is safe to repeat and nothing user-visible depends on it.
      if (idToken != null) {
        try {
          await billing.erase(idToken);
        } catch (_) {}
      }
      // currentUserProvider emits null and app.dart swaps to the auth gate.
    } on AccountDeletionNeedsRecentLogin {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.deleteAccountNeedsRecentLogin)),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.deleteAccountError)),
      );
    }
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

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(subscriptionServiceProvider).restorePurchases();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.restorePurchasesRequested)));
      }
    } catch (error, stack) {
      assert(() {
        final code =
            error is BillingClientException ? error.code : 'unexpected';
        debugPrintStack(
            label: 'Restore request failed (${error.runtimeType}, $code)',
            stackTrace: stack);
        return true;
      }());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.purchaseVerificationPending)));
      }
    }
  }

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

    return StickerCard(
      color: isPremium ? const Color(0xFFE9F3EC) : Colors.white,
      padding: EdgeInsets.zero,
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
                  isPremium
                      ? l10n.currentPlanPremiumTitle
                      : l10n.currentPlanFreeTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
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
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            const SizedBox(height: 12),
            if (isPremium) ...[
              Row(
                children: [
                  const Icon(Icons.check_circle,
                      color: AppTheme.primaryGreen, size: 18),
                  const SizedBox(width: 6),
                  Text(l10n.activeSubscriptionLabel),
                  const SizedBox(width: 10),
                  if (entitlement.billingPeriod != null)
                    Text(
                      entitlement.billingPeriod == BillingPeriod.yearly
                          ? l10n.planYearlyLabel
                          : l10n.planMonthlyLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              if (entitlement.expiresAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.renewalDateLabel(_formatDate(entitlement.expiresAt!)),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _restore(context, ref),
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(l10n.restorePurchasesCta)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _openManageSubscription(context),
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(l10n.manageSubscriptionCta)),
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
