import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/molokheya_logo.dart';
import '../../widgets/shop_front.dart';

/// Shown once, before any locale is chosen. Text is hardcoded bilingually
/// here (rather than via AppLocalizations) because no locale exists yet.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: ShopBackdrop(
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      minHeight: constraints.maxHeight > 64
                          ? constraints.maxHeight - 64
                          : 0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const MolokheyaLogo(size: 120),
                      const SizedBox(height: 20),
                      const ShopSign(text: 'Molokheya'),
                      const SizedBox(height: 8),
                      const Text(
                        'ملوخية',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.greenText),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Real Egyptian meal planning',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkColor),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Choose your language\nاختار لغتك',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.darkColor.withValues(alpha: 0.75)),
                      ),
                      const SizedBox(height: 32),
                      // English is the default language, so it comes first and
                      // takes the gold call to action; Arabic is the outlined
                      // choice directly below.
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            ref.read(analyticsProvider).log(
                                AnalyticsEvents.languageChosen,
                                {'language': 'en'});
                            ref
                                .read(localeControllerProvider.notifier)
                                .setLocale(const Locale('en'));
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child:
                                Text('English', style: TextStyle(fontSize: 18)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            ref.read(analyticsProvider).log(
                                AnalyticsEvents.languageChosen,
                                {'language': 'ar'});
                            ref
                                .read(localeControllerProvider.notifier)
                                .setLocale(const Locale('ar'));
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child:
                                Text('العربية', style: TextStyle(fontSize: 18)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
