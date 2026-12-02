import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/core/subscription/subscription_store_warmup.dart';
import 'package:molokheya/core/subscription/subscription_config.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/data/repositories/purchase_repository.dart';
import 'package:molokheya/data/repositories/promo_code_repository.dart';
import 'package:molokheya/data/services/billing_client.dart';
import 'package:molokheya/features/subscription/subscription_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'subscription_service_test.dart' as fixtures;

ProductDetailsResponse catalog() => ProductDetailsResponse(productDetails: [
      ProductDetails(
          id: SubscriptionConfig.monthlyProductId,
          title: 'Monthly',
          description: 'Fixture',
          price: r'$0.99',
          rawPrice: 0.99,
          currencyCode: 'USD'),
      ProductDetails(
          id: SubscriptionConfig.yearlyProductId,
          title: 'Yearly',
          description: 'Fixture',
          price: r'$12.99',
          rawPrice: 12.99,
          currencyCode: 'USD'),
    ], notFoundIDs: []);

final vertical = find
    .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
    .first;

Future<GoRouter> pumpCheckout(
    WidgetTester tester, fixtures.Purchases store, fixtures.Billing billing,
    {String language = 'en',
    double scale = 1,
    double width = 375,
    bool warmup = false,
    String initial = '/subscription',
    List<Override> extra = const []}) async {
  SharedPreferences.setMockInitialValues({'locale_code': language});
  await tester.binding.setSurfaceSize(Size(width, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(initialLocation: initial, routes: [
    GoRoute(
        path: '/home',
        builder: (_, __) => const Scaffold(body: Text('Home content'))),
    GoRoute(
        path: '/subscription', builder: (_, __) => const SubscriptionScreen()),
  ]);
  addTearDown(router.dispose);
  final app = MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light(),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate
      ],
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!));
  await tester.pumpWidget(ProviderScope(overrides: [
    currentUidProvider.overrideWithValue('qa-checkout'),
    purchaseRepositoryProvider.overrideWithValue(store),
    billingClientProvider.overrideWithValue(billing),
    promoCodeRepositoryProvider.overrideWithValue(fixtures.Promos()),
    isPremiumProvider.overrideWithValue(false),
    ...extra,
  ], child: warmup ? SubscriptionStoreWarmup(child: app) : app));
  await tester.pump();
  return router;
}

Future<void> cleanup(WidgetTester tester, fixtures.Purchases store,
    fixtures.Billing billing) async {
  if (store.productGate != null && !store.productGate!.isCompleted) {
    store.productGate!.complete(catalog());
  }
  if (billing.contextGate != null && !billing.contextGate!.isCompleted) {
    billing.contextGate!.complete(fixtures.accountToken);
  }
  await tester.pumpWidget(const SizedBox.shrink());
  await store.events.close();
}

void main() {
  for (final language in ['en', 'ar']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          '$language $scale: choices render while prices and context load in parallel',
          (tester) async {
        final store = fixtures.Purchases()
          ..productGate = Completer<ProductDetailsResponse>();
        final billing = fixtures.Billing()..contextGate = Completer<String>();
        try {
          await pumpCheckout(tester, store, billing,
              language: language, scale: scale, width: scale == 2 ? 320 : 375);
          final l10n = AppLocalizations.of(
              tester.element(find.byType(SubscriptionScreen)))!;
          await tester.scrollUntilVisible(
              find.text(l10n.subscriptionPricesLoading).hitTestable(), 180,
              scrollable: vertical);
          expect(find.text(l10n.planMonthlyLabel), findsOneWidget);
          expect(find.text(l10n.planYearlyLabel), findsOneWidget);
          expect(
              tester
                  .widget<FilledButton>(find.widgetWithText(
                      FilledButton, l10n.subscriptionPricesLoading))
                  .onPressed,
              isNull);
          expect(store.queries, 1);
          expect(billing.contexts, 1);
          expect(store.buys, 0);
          expect(tester.takeException(), isNull);
        } finally {
          await cleanup(tester, store, billing);
        }
      });
    }
  }
  testWidgets(
      'startup prefetch leaves Home usable and is reused by the paywall',
      (tester) async {
    final store = fixtures.Purchases()
      ..productGate = Completer<ProductDetailsResponse>();
    final billing = fixtures.Billing();
    try {
      final router = await pumpCheckout(tester, store, billing,
          warmup: true, initial: '/home');
      expect(find.text('Home content'), findsOneWidget);
      expect(store.queries, 1);
      expect(billing.contexts, 0);
      store.productGate!.complete(catalog());
      await tester.pumpAndSettle();
      router.push('/subscription');
      await tester.pumpAndSettle();
      expect(store.queries, 1);
      expect(billing.contexts, 1);
    } finally {
      await cleanup(tester, store, billing);
    }
  });
  testWidgets(
      'returning to the app refreshes store prices without preparing billing on Home',
      (tester) async {
    final store = fixtures.Purchases()
      ..productGate =
          (Completer<ProductDetailsResponse>()..complete(catalog()));
    final billing = fixtures.Billing();
    try {
      await pumpCheckout(tester, store, billing,
          warmup: true, initial: '/home');
      await tester.pumpAndSettle();
      expect(store.queries, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(store.queries, 2);
      expect(billing.contexts, 0);
    } finally {
      await cleanup(tester, store, billing);
    }
  });
  testWidgets('a failed catalog lookup has a working retry', (tester) async {
    final store = fixtures.Purchases()
      ..queryFailure = const BillingClientException('store_unavailable');
    final billing = fixtures.Billing();
    try {
      await pumpCheckout(tester, store, billing);
      await tester.pumpAndSettle();
      final l10n =
          AppLocalizations.of(tester.element(find.byType(SubscriptionScreen)))!;
      await tester.scrollUntilVisible(
          find.text(l10n.retryCta).hitTestable(), 180,
          scrollable: vertical);
      store.queryFailure = null;
      store.productGate = Completer<ProductDetailsResponse>()
        ..complete(catalog());
      await tester.tap(find.text(l10n.retryCta));
      await tester.pumpAndSettle();
      expect(store.queries, 2);
      expect(find.text(l10n.retryCta), findsNothing);
      expect(find.text(r'$0.99'), findsOneWidget);
    } finally {
      await cleanup(tester, store, billing);
    }
  });
  testWidgets(
      'Subscribe shares pending preparation and gives immediate feedback',
      (tester) async {
    final store = fixtures.Purchases()
      ..productGate =
          (Completer<ProductDetailsResponse>()..complete(catalog()));
    final billing = fixtures.Billing()..contextGate = Completer<String>();
    try {
      await pumpCheckout(tester, store, billing);
      await tester.pumpAndSettle();
      final l10n =
          AppLocalizations.of(tester.element(find.byType(SubscriptionScreen)))!;
      await tester.scrollUntilVisible(
          find.widgetWithText(FilledButton, l10n.subscribeCta).hitTestable(),
          180,
          scrollable: vertical);
      await tester.tap(find.widgetWithText(FilledButton, l10n.subscribeCta));
      await tester.pump();
      expect(find.text(l10n.purchasePreparingCheckout), findsOneWidget);
      expect(store.buys, 0);
      expect(store.queries, 1);
      expect(billing.contexts, 1);
      billing.contextGate!.complete(fixtures.accountToken);
      await tester.pumpAndSettle();
      expect(store.buys, 1);
      expect(store.queries, 1);
      expect(billing.contexts, 1);
    } finally {
      await cleanup(tester, store, billing);
    }
  });
}
