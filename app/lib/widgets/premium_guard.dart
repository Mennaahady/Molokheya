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
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MolokheyaLogo(size: 44),
              const SizedBox(height: 10),
              // The Molokheya+ mark, and the one gold thing on an otherwise
              // free screen, so it should read as struck metal rather than as
              // a flat swatch.
              //
              // Gold carries the pill and dark carries the type, not the other
              // way round: gold as type scored 1.54:1 on this light card and
              // never clears 3.93:1 on any brand green, while dark on the sheen
              // holds between 6.27:1 and 13.43:1 wherever the highlight falls.
              DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: AppTheme.goldSheen,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                  child: Text(
                    l10n.premiumLockedTitle,
                    style: const TextStyle(
                        color: AppTheme.darkColor, fontWeight: FontWeight.w700, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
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
              // Gold, not the app's green. Every other primary action in the
              // app is green; this one is the only thing on the screen that
              // costs money, and a green button made it read as one more
              // ordinary action. Dark type on the sheen holds between 6.27:1
              // and 13.43:1, so it is legible wherever the highlight falls.
              //
              // Ink carries the gradient and the button keeps its own
              // semantics on top of it, so this is still a real button to a
              // screen reader rather than a tappable decoration.
              Ink(
                decoration: const BoxDecoration(
                  gradient: AppTheme.goldSheen,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: FilledButton(
                  onPressed: () => context.go('/subscription'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: AppTheme.darkColor,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(l10n.premiumUnlockCta),
                ),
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
