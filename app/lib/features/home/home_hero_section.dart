import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/chalk.dart';

/// Picked once per app session and cached — not re-rolled on every
/// rebuild, so the greeting doesn't change while the user is mid-read.
/// Swap the body for `DateTime.now().weekday % 10` to make the pick
/// deterministic per day-of-week instead of per session.
final heroPhraseIndexProvider = Provider<int>((ref) => Random().nextInt(10));

/// The dynamic hero greeting at the top of Home: a headline picked from a
/// rotating set of phrases (see app_en.arb / app_ar.arb, keys
/// `heroPhrase1`..`heroPhrase10`) plus a fixed supporting line. Replaces the
/// old static "From the Egyptian kitchen to your home" tagline.
class HomeHeroSection extends ConsumerWidget {
  /// Renders light-on-dark, for use inside [BrandHeaderBand]. The green
  /// headline and muted subtitle only work on the cream background.
  final bool onDark;
  final bool compact;

  const HomeHeroSection({super.key, this.onDark = false, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final phrases = [
      l10n.heroPhrase1,
      l10n.heroPhrase2,
      l10n.heroPhrase3,
      l10n.heroPhrase4,
      l10n.heroPhrase5,
      l10n.heroPhrase6,
      l10n.heroPhrase7,
      l10n.heroPhrase8,
      l10n.heroPhrase9,
      l10n.heroPhrase10,
    ];
    final phraseIndex = ref.watch(heroPhraseIndexProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // On the chalkboard the lettering is chalk; on the cream page it is
        // the plain green headline it always was.
        if (onDark)
          ChalkText(
            phrases[phraseIndex],
            style: (compact
                    ? Theme.of(context).textTheme.titleLarge
                    : Theme.of(context).textTheme.headlineSmall)
                ?.copyWith(fontWeight: FontWeight.w700),
          )
        else
          Text(
            phrases[phraseIndex],
            style: (compact
                    ? Theme.of(context).textTheme.titleLarge
                    : Theme.of(context).textTheme.headlineSmall)
                ?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.greenText,
            ),
          ),
        if (!compact) const SizedBox(height: 6),
        if (!compact && onDark)
          ChalkText(
            l10n.heroSubtitle,
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else if (!compact)
          Text(
            l10n.heroSubtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
      ],
    );
  }
}
