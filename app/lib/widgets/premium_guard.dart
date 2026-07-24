import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/subscription/subscription_service.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import 'molokheya_logo.dart';

/// Gates premium content — reads [isPremiumProvider] once, in one place, so
/// individual features never need their own subscription check. Renders
/// [child] untouched for premium users.
///
/// For everyone else, this deliberately never blocks navigation: it's an
/// inline replacement for one section of a screen (a blurred glimpse of
/// [child] plus an unlock card when [showBlurredPreview] is true, or just
/// the unlock card alone otherwise), not a full-screen modal — the tab bar,
/// back button, and every other screen stay reachable, so there's nothing
/// to "dismiss" beyond navigating away normally.
class PremiumGuard extends ConsumerWidget {
  final Widget child;
  final String featureTitle;
  final String? featureDescription;
  final bool showBlurredPreview;

  const PremiumGuard({
    super.key,
    required this.child,
    required this.featureTitle,
    this.featureDescription,
    this.showBlurredPreview = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumProvider);
    if (isPremium) return child;

    final l10n = AppLocalizations.of(context)!;
    // Bounded max width (never sprawls to fill a wide/tall Positioned.fill
    // ancestor) and wrapped in its own scroll view (never clipped with an
    // unreachable button on a short viewport) — both matter here since this
    // card sits inside a Stack that can hand it much more space than its
    // content needs.
    final unlockCard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Card(
        color: AppTheme.cream,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MolokheyaLogo(size: 44),
              const SizedBox(height: 10),
              Text(
                l10n.premiumLockedTitle,
                style: const TextStyle(color: AppTheme.accentGold, fontWeight: FontWeight.w700, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                featureTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                featureDescription ?? l10n.premiumLockedGenericDescription,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/subscription'),
                child: Text(l10n.premiumUnlockCta),
              ),
            ],
          ),
        ),
      ),
    );

    if (!showBlurredPreview) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: unlockCard,
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: child,
            ),
          ),
        ),
        Positioned.fill(
          child: Container(
            color: Colors.black.withValues(alpha: 0.25),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: unlockCard,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
