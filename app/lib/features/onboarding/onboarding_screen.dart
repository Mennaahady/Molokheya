import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/locale_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/molokheya_logo.dart';

/// Shown once, before any locale is chosen. Text is hardcoded bilingually
/// here (rather than via AppLocalizations) because no locale exists yet.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryGreen, AppTheme.darkColor],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: MolokheyaTexture()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const MolokheyaLogo(size: 120, rounded: true),
                    const SizedBox(height: 20),
                    const Text(
                      'Molokheya',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const Text(
                      'ملوخية',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accentGold),
                    ),
                    const SizedBox(height: 10),
                    // Accent gold, matching the marketing site's hero so the
                    // app opens on the same note a visitor just arrived from.
                    // Gold clears AA this far down the gradient (~5.5:1); it
                    // would fail nearer the logo where the green is still
                    // bright, so it stays below the wordmark.
                    const Text(
                      'Real Egyptian meal planning',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: AppTheme.accentGold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Choose your language\nاختر لغتك',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 32),
                    // English is the primary (filled) choice and comes
                    // first: it is the default language. Arabic stays a
                    // first-class option directly below, just not the
                    // emphasised one.
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.secondaryGreen,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => ref
                            .read(localeControllerProvider.notifier)
                            .setLocale(const Locale('en')),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('English', style: TextStyle(fontSize: 18)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white, width: 1.5),
                        ),
                        onPressed: () => ref
                            .read(localeControllerProvider.notifier)
                            .setLocale(const Locale('ar')),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('العربية', style: TextStyle(fontSize: 18)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Gold rule along the bottom edge, carried over from the link
            // preview card so the app closes the same frame the card opens.
            // Sits outside SafeArea deliberately: it should meet the screen
            // edge rather than float above the gesture bar.
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SizedBox(
                height: 6,
                child: ColoredBox(color: AppTheme.accentGold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
