import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:molokheya/core/subscription/subscription_config.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/data/models/entitlement.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/data/repositories/promo_code_repository.dart';
import 'package:molokheya/data/repositories/purchase_repository.dart';
import 'package:molokheya/data/repositories/subscription_repository.dart';
import 'package:molokheya/data/services/billing_client.dart';

const accountToken = '12345678-1234-4234-8234-123456789012';
final testUidProvider = StateProvider<String>((ref) => 'qa-owner');

class Purchases implements PurchaseRepository {
  final events = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <PurchaseDetails>[];
  String? boundToken;
  PurchaseDetails? restored;
  int queries = 0, buys = 0;
  Object? queryFailure;
  Completer<ProductDetailsResponse>? productGate;
  ProductDetails? purchasedProduct;
  void emit(PurchaseDetails purchase) => events.add([purchase]);
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => events.stream;
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completed.add(purchase);
  }

  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProducts() async {
    queries++;
    if (queryFailure != null) throw queryFailure!;
    if (productGate != null) return productGate!.future;
    return ProductDetailsResponse(productDetails: [
      ProductDetails(
          id: SubscriptionConfig.monthlyProductId,
          title: 'Monthly',
          description: 'Test product',
          price: 'EGP 1',
          rawPrice: 1,
          currencyCode: 'EGP')
    ], notFoundIDs: []);
  }

  @override
  Future<bool> buy(ProductDetails product, {String? accountToken}) async {
    boundToken = accountToken;
    buys++;
    purchasedProduct = product;
    return true;
  }

  @override
  Future<void> restorePurchases({String? accountToken}) async {
    boundToken = accountToken;
    if (restored != null) emit(restored!);
  }
}

class Subscriptions implements SubscriptionRepository {
  final saved = <Entitlement>[];
  Future<void> save(String uid, Entitlement entitlement) async {
    saved.add(entitlement);
  }

  @override
  Stream<Entitlement?> watch(String uid) => const Stream.empty();
}

class Promos implements PromoCodeRepository {
  PromoCodeRedemptionResult result = PromoCodeRedemptionResult.notFound;
  @override
  Future<PromoCodeRedemption> redeem(String rawCode, String uid) async =>
      PromoCodeRedemption(
          result: result,
          grantsDays: result == PromoCodeRedemptionResult.success ? 14 : null);
}

class Billing extends BillingClient {
  int verifications = 0;
  String? error;
  Completer<void>? pending;
  int contexts = 0;
  Completer<String>? contextGate;
  String? contextFailure;
  @override
  Future<String> purchaseContext() async {
    contexts++;
    if (contextFailure != null) throw BillingClientException(contextFailure!);
    if (contextGate != null) return contextGate!.future;
    return accountToken;
  }

  @override
  Future<void> verify(
      {required String platform,
      required String productId,
      required String proof,
      String? transactionId}) async {
    verifications++;
    if (pending != null) await pending!.future;
    if (error != null) throw BillingClientException(error!);
  }
}

PurchaseDetails purchase(PurchaseStatus status, {String? productId}) =>
    PurchaseDetails(
      productID: productId ?? SubscriptionConfig.monthlyProductId,
      verificationData: PurchaseVerificationData(
          localVerificationData: 'test',
          serverVerificationData: 'test-token',
          source: 'google_play'),
      transactionDate: '0',
      status: status,
    );
Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 20));
void main() {
  late Purchases purchases;
  late Subscriptions subscriptions;
  late Promos promos;
  late Billing billing;
  late ProviderContainer container;
  var containerDisposed = false;
  setUp(() {
    containerDisposed = false;
    purchases = Purchases();
    subscriptions = Subscriptions();
    promos = Promos();
    billing = Billing();
    container = ProviderContainer(overrides: [
      currentUidProvider.overrideWith((ref) => ref.watch(testUidProvider)),
      purchaseRepositoryProvider.overrideWithValue(purchases),
      subscriptionRepositoryProvider.overrideWithValue(subscriptions),
      promoCodeRepositoryProvider.overrideWithValue(promos),
      billingClientProvider.overrideWithValue(billing)
    ]);
    container.read(subscriptionServiceProvider);
  });
  tearDown(() async {
    if (!containerDisposed) container.dispose();
    await purchases.events.close();
  });
  test('Subscribe reuses the product already loaded for the visible paywall',
      () async {
    final displayed =
        container.listen(subscriptionProductsProvider, (_, __) {});
    addTearDown(displayed.close);
    final products = await container.read(subscriptionProductsProvider.future);
    await container.read(subscriptionServiceProvider).buyMonthly();
    expect(purchases.queries, 1);
    expect(purchases.purchasedProduct, same(products.single));
  });
  test('product lookup runs while the server context is still pending',
      () async {
    billing.contextGate = Completer<String>();
    final buy = container.read(subscriptionServiceProvider).buyMonthly();
    await flush();
    try {
      expect(purchases.queries, 1);
      expect(purchases.buys, 0);
    } finally {
      billing.contextGate!.complete(accountToken);
      await buy;
    }
  });
  test('changing accounts during preparation cannot launch a bound purchase',
      () async {
    billing.contextGate = Completer<String>();
    final buy = container.read(subscriptionServiceProvider).buyMonthly();
    await flush();
    container.read(testUidProvider.notifier).state = 'qa-other';
    billing.contextGate!.complete(accountToken);
    await expectLater(
        buy,
        throwsA(isA<BillingClientException>()
            .having((e) => e.code, 'code', 'account_changed')));
    expect(purchases.buys, 0);
  });
  testWidgets('a catalog prefetch expires when no paywall is displaying it',
      (tester) async {
    try {
      await container.read(subscriptionProductsProvider.future);
      expect(purchases.queries, 1);
      await tester.pump(const Duration(seconds: 31));
      await tester.pump();
      await container.read(subscriptionProductsProvider.future);
      expect(purchases.queries, 2);
    } finally {
      container.dispose();
      containerDisposed = true;
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
  test('a failed warmed context is retried by an explicit Subscribe attempt',
      () async {
    billing.contextFailure = 'billing_unavailable';
    final visible = container.listen(checkoutAccountTokenProvider, (_, __) {});
    addTearDown(visible.close);
    await expectLater(container.read(checkoutAccountTokenProvider.future),
        throwsA(isA<BillingClientException>()));
    billing.contextFailure = null;
    await container.read(subscriptionServiceProvider).buyMonthly();
    expect(billing.contexts, 2);
    expect(purchases.buys, 1);
  });
  test('warmed account context is replaced after the signed-in uid changes',
      () async {
    final visible = container.listen(checkoutAccountTokenProvider, (_, __) {});
    addTearDown(visible.close);
    await container.read(checkoutAccountTokenProvider.future);
    expect(billing.contexts, 1);
    container.read(testUidProvider.notifier).state = 'qa-other';
    await container.read(checkoutAccountTokenProvider.future);
    expect(billing.contexts, 2);
  });
  test(
      'successful purchase is verified before completion and never grants locally',
      () async {
    billing.pending = Completer<void>();
    purchases.emit(purchase(PurchaseStatus.purchased));
    await flush();
    expect(purchases.completed, isEmpty);
    expect(container.read(billingVerificationBusyProvider), isTrue);
    billing.pending!.complete();
    await flush();
    expect(billing.verifications, 1);
    expect(purchases.completed, hasLength(1));
    expect(subscriptions.saved, isEmpty);
    expect(container.read(billingVerificationBusyProvider), isFalse);
  });
  test(
      'verification failure leaves transaction pending and exposes retry feedback',
      () async {
    billing.error = 'billing_unavailable';
    purchases.emit(purchase(PurchaseStatus.purchased));
    await flush();
    expect(purchases.completed, isEmpty);
    expect(subscriptions.saved, isEmpty);
    expect(container.read(billingVerificationIssueProvider),
        'verification_pending');
  });
  test('pending, canceled and failed events do not grant or acknowledge',
      () async {
    for (final status in [
      PurchaseStatus.pending,
      PurchaseStatus.canceled,
      PurchaseStatus.error
    ]) {
      purchases.emit(purchase(status));
    }
    await flush();
    expect(billing.verifications, 0);
    expect(purchases.completed, isEmpty);
    expect(subscriptions.saved, isEmpty);
  });
  test('unknown products never reach verification or completion', () async {
    purchases
        .emit(purchase(PurchaseStatus.purchased, productId: 'unrecognized'));
    await flush();
    expect(billing.verifications, 0);
    expect(purchases.completed, isEmpty);
  });
  test('duplicate concurrent delivery is verified once', () async {
    billing.pending = Completer<void>();
    final value = purchase(PurchaseStatus.purchased);
    purchases.emit(value);
    purchases.emit(value);
    await flush();
    expect(billing.verifications, 1);
    billing.pending!.complete();
    await flush();
    expect(purchases.completed, hasLength(1));
  });
  test(
      'new purchase passes only the server-created opaque account token to the store',
      () async {
    await container.read(subscriptionServiceProvider).buyMonthly();
    expect(purchases.boundToken, accountToken);
    expect(purchases.boundToken, isNot('qa-owner'));
    expect(subscriptions.saved, isEmpty);
  });
  test('restore waits for verification and reports an actual verified count',
      () async {
    purchases.restored = purchase(PurchaseStatus.restored);
    expect(await container.read(subscriptionServiceProvider).restorePurchases(),
        1);
    expect(purchases.completed, hasLength(1));
    expect(purchases.boundToken, accountToken);
    expect(subscriptions.saved, isEmpty);
  });
  test(
      'empty and expired restores do not claim an active purchase was restored',
      () async {
    expect(await container.read(subscriptionServiceProvider).restorePurchases(),
        0);
    purchases.restored = purchase(PurchaseStatus.restored);
    billing.error = 'purchase_inactive';
    expect(await container.read(subscriptionServiceProvider).restorePurchases(),
        0);
    expect(purchases.completed, isEmpty);
  });
  test('failed restore cannot return a success count', () async {
    purchases.restored = purchase(PurchaseStatus.restored);
    billing.error = 'billing_unavailable';
    await expectLater(
        container.read(subscriptionServiceProvider).restorePurchases(),
        throwsA(isA<BillingClientException>()));
  });
  test('server-handled promo success does not write a client entitlement',
      () async {
    promos.result = PromoCodeRedemptionResult.success;
    expect(
        (await container
                .read(subscriptionServiceProvider)
                .redeemPromoCode('QA14'))
            .grantsDays,
        14);
    expect(subscriptions.saved, isEmpty);
  });
  test('free is the default until a verified server record is observed', () {
    expect(container.read(entitlementProvider).tier, SubscriptionTier.free);
    expect(container.read(isPremiumProvider), isFalse);
  });
}
