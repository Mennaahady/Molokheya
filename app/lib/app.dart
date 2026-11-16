import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/analytics/analytics.dart';
import 'core/localization/locale_controller.dart';
import 'core/reminders/reminder_scheduler.dart';
import 'core/router/app_router.dart';
import 'core/subscription/subscription_service.dart';
import 'core/subscription/subscription_store_warmup.dart';
import 'core/theme/app_theme.dart';
import 'data/services/auth_service.dart';
import 'features/assistant/assistant_overlay.dart';
import 'features/auth/auth_gate_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'l10n/app_localizations.dart';
import 'widgets/molokheya_logo.dart';
import 'widgets/shop_front.dart';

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
      error: (error, stackTrace) =>
          _shell(locale, _SplashScreen(error: error.toString())),
      data: (user) => user == null
          ? _shell(locale, const AuthGateScreen())
          : _SignedInApp(locale: locale),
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
class _SignedInApp extends ConsumerStatefulWidget {
  final Locale locale;

  const _SignedInApp({required this.locale});

  @override
  ConsumerState<_SignedInApp> createState() => _SignedInAppState();
}

class _SignedInAppState extends ConsumerState<_SignedInApp>
    with WidgetsBindingObserver {
  String? _lastScreen;

  /// One screen_view per change of screen, named without ids or queries.
  void _logScreen() {
    final name = screenNameForLocation(
        appRouter.routeInformationProvider.value.uri.toString());
    if (name == _lastScreen) return;
    _lastScreen = name;
    ref.read(analyticsProvider).log('screen_view', {'screen_name': name});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appRouter.routerDelegate.addListener(_logScreen);
    WidgetsBinding.instance.addPostFrameCallback((_) => _logScreen());
    // Arriving from the sign-in form, the keyboard can still be open.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusManager.instance.primaryFocus?.unfocus();
      SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    });
    final reminders = ref.read(reminderNotificationServiceProvider);
    // A tapped reminder opens its screen. Cold starts are handled below.
    reminders.onOpenRoute = _openReminderRoute;
    reminders.launchRoute().then((route) {
      if (route != null) _openReminderRoute(route);
    }).catchError((_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await reminders.requestPermissionOnce();
      if (!mounted) return;
      ref.invalidate(reminderPermissionProvider);
      ref.read(reminderRefreshTickProvider.notifier).state++;
    });
  }

  /// Opens the screen a reminder points at. The idea reminder carries
  /// `surprise=1`; it is swapped for a fresh token so that tapping it again
  /// on another day starts another spin even though Home is already open.
  void _openReminderRoute(String route) {
    final token = DateTime.now().millisecondsSinceEpoch.toString();
    appRouter.go(route.replaceFirst('surprise=1', 'surprise=$token'));
  }

  @override
  void dispose() {
    appRouter.routerDelegate.removeListener(_logScreen);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Every return to the app rebuilds the seven-day window from now.
    if (state == AppLifecycleState.resumed) {
      ref.read(reminderRefreshTickProvider.notifier).state++;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(subscriptionServiceProvider);
    ref.watch(reminderSchedulerProvider);

    return SubscriptionStoreWarmup(
        child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Molokheya',
      theme: AppTheme.light(),
      scrollBehavior: AppScrollBehavior(),
      locale: widget.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: _localizationsDelegates,
      routerConfig: appRouter,
      builder: (context, child) =>
          AssistantOverlay(child: _dismissKeyboardOnTap(context, child)),
    ));
  }
}

/// Taps outside a text field close the keyboard. Flutter does not do this on
/// its own, and on an iPhone the keyboard from the sign-in form stayed up
/// over Home and Settings (2026-10-14).
Widget _dismissKeyboardOnTap(BuildContext context, Widget? child) {
  return GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
    child: child ?? const SizedBox.shrink(),
  );
}

class _SplashScreen extends StatelessWidget {
  final String? error;

  const _SplashScreen({this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        // Cream with the shop awning across the top, like every other screen.
        child: ShopBackdrop(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MolokheyaLogo(size: 88),
                  const SizedBox(height: 16),
                  ShopEntrance(
                    slideY: 14,
                    scaleFrom: 0.92,
                    delay: const Duration(milliseconds: 150),
                    child: ShopSign(
                        text: AppLocalizations.of(context)?.appTitle ??
                            'Molokheya'),
                  ),
                  if (AppLocalizations.of(context) != null) ...[
                    const SizedBox(height: 12),
                    ShopEntrance(
                      slideY: 8,
                      delay: const Duration(milliseconds: 300),
                      child: Text(
                        AppLocalizations.of(context)!.heroSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppTheme.darkColor.withValues(alpha: 0.8),
                            fontSize: 15),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (error == null)
                    const CircularProgressIndicator(
                        color: AppTheme.primaryGreen)
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(AppLocalizations.of(context)!.dataLoadError,
                          style: const TextStyle(color: AppTheme.darkColor),
                          textAlign: TextAlign.center),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
