import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/locale_controller.dart';
import 'core/router/app_router.dart';
import 'core/subscription/subscription_service.dart';
import 'core/theme/app_theme.dart';
import 'data/services/auth_service.dart';
import 'features/auth/auth_gate_screen.dart';
import 'features/auth/phone_verification_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'l10n/app_localizations.dart';
import 'widgets/molokheya_logo.dart';

const _localizationsDelegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

class MolokheyaApp extends ConsumerWidget {
  const MolokheyaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider);

    if (locale == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        scrollBehavior: AppScrollBehavior(),
        home: const OnboardingScreen(),
      );
    }

    final userAsync = ref.watch(currentUserProvider);

    return userAsync.when(
      loading: () => _shell(locale, const _SplashScreen()),
      error: (error, stackTrace) => _shell(locale, _SplashScreen(error: error.toString())),
      data: (user) {
        if (user == null) return _shell(locale, const AuthGateScreen());

        // The required sign-up phone-OTP step — every signed-in account
        // (email/password or Google) must complete this once before
        // reaching the main app; see phone_verification_screen.dart.
        final phoneVerifiedAsync = ref.watch(phoneVerifiedProvider);
        return phoneVerifiedAsync.when(
          loading: () => _shell(locale, const _SplashScreen()),
          error: (error, stackTrace) => _shell(locale, _SplashScreen(error: error.toString())),
          data: (verified) => verified
              ? _SignedInApp(locale: locale)
              : _shell(locale, const PhoneVerificationScreen()),
        );
      },
    );
  }

  /// Plain (non-router) MaterialApp for screens that don't need go_router —
  /// splash and the sign-in/sign-up gate. Kept separate from the
  /// MaterialApp.router branch above so there's never more than one
  /// MaterialApp mounted at a time.
  Widget _shell(Locale locale, Widget home) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Molokheya',
      theme: AppTheme.light(),
      scrollBehavior: AppScrollBehavior(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: _localizationsDelegates,
      home: home,
    );
  }
}

/// Wraps the routed app for a signed-in user — exists only so
/// [subscriptionServiceProvider] can be watched here, once, keeping its
/// purchase-stream listener alive for the whole session (a plain read
/// inside MaterialApp.router's builder would work too, but this keeps the
/// subscription wiring visually separate from routing/theme setup).
class _SignedInApp extends ConsumerWidget {
  final Locale locale;

  const _SignedInApp({required this.locale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(subscriptionServiceProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Molokheya',
      theme: AppTheme.light(),
      scrollBehavior: AppScrollBehavior(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: _localizationsDelegates,
      routerConfig: appRouter,
    );
  }
}

class _SplashScreen extends StatelessWidget {
  final String? error;

  const _SplashScreen({this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryGreen, AppTheme.darkColor],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MolokheyaLogo(size: 88),
              const SizedBox(height: 24),
              if (error == null)
                const CircularProgressIndicator(color: Colors.white)
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(error!, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
