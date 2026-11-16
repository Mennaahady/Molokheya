import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../analytics/analytics.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../../data/models/entitlement.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/repositories/promo_code_repository.dart';
import '../../data/repositories/purchase_repository.dart';
import '../../data/repositories/subscription_repository.dart';
import '../../data/services/billing_client.dart';
import 'subscription_config.dart';

/// Store events are submitted to the server. Client timestamps never grant Plus.
class SubscriptionService {
  final Ref _ref;
  final PurchaseRepository _purchases;
  final PromoCodeRepository _promoCodes;
  final BillingClient _billing;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final Set<String> _processing = {};
  final Set<Future<void>> _pending = {};
  bool _disposed = false;
  int _verifiedCount = 0, _failedCount = 0;
  SubscriptionService(
      this._ref, this._purchases, this._promoCodes, this._billing) {
    _subscription = _purchases.purchaseStream.listen((batch) {
      late Future<void> work;
      work = _onPurchaseUpdate(batch).whenComplete(() => _pending.remove(work));
      _pending.add(work);
    }, onError: (_) => _issue('store_unavailable'));
  }
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
  }

  void _issue(String code) {
    if (!_disposed) {
      _ref.read(billingVerificationIssueProvider.notifier).state = code;
    }
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    String uid;
    try {
      uid = _ref.read(currentUidProvider);
    } catch (_) {
      _issue('unauthorized');
      return;
    }
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.error) {
        _failedCount++;
        _issue('store_failed');
        continue;
      }
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }
      final key =
          '${purchase.verificationData.source}:${purchase.purchaseID}:${purchase.productID}:${purchase.verificationData.serverVerificationData}';
      if (!_processing.add(key)) continue;
      if (!_disposed) {
        _ref.read(billingVerificationBusyProvider.notifier).state = true;
        _ref.read(billingVerificationIssueProvider.notifier).state = null;
      }
      try {
        if (!SubscriptionConfig.allProductIds.contains(purchase.productID)) {
          throw const BillingClientException('invalid_purchase');
        }
        final source = purchase.verificationData.source;
        if (!const ['google_play', 'app_store'].contains(source)) {
          throw const BillingClientException('invalid_purchase');
        }
        final proof =
            source == 'app_store' && (purchase.purchaseID?.isNotEmpty ?? false)
                ? purchase.purchaseID ?? ''
                : purchase.verificationData.serverVerificationData;
        await _billing.verify(
            platform: source,
            productId: purchase.productID,
            proof: proof,
            transactionId: source == 'app_store' ? purchase.purchaseID : null);
        if (!_disposed && _ref.read(currentUidProvider) != uid) {
          throw const BillingClientException('account_changed');
        }
        await _purchases.completePurchase(purchase);
        _verifiedCount++;
      } catch (error) {
        if (error is BillingClientException &&
            error.code == 'purchase_inactive') {
          // Finish only the verified inactive StoreKit transaction. Never
          // acknowledge an inactive/rejected Play purchase.
          if (purchase.verificationData.source == 'app_store') {
            try {
              await _purchases.completePurchase(purchase);
            } catch (_) {}
          }
        } else {
          _failedCount++;
          _issue('verification_pending');
        }
      } finally {
        _processing.remove(key);
        if (!_disposed) {
          _ref.read(billingVerificationBusyProvider.notifier).state =
              _processing.isNotEmpty;
        }
      }
    }
  }

  Future<void> buyMonthly() => _buy(SubscriptionConfig.monthlyProductId);
  Future<void> buyYearly() => _buy(SubscriptionConfig.yearlyProductId);
  Future<void> _buy(String productId) async {
    _ref.read(analyticsProvider).log(AnalyticsEvents.purchaseStarted, {
      'plan': productId == SubscriptionConfig.yearlyProductId ? 'yearly' : 'monthly',
    });
    final uid = _ref.read(currentUidProvider);
    if (_ref.read(checkoutAccountTokenProvider).hasError) {
      _ref.invalidate(checkoutAccountTokenProvider);
    }
    final prepared = await Future.wait<Object>([
      _ref.read(subscriptionProductsProvider.future),
      _ref.read(checkoutAccountTokenProvider.future),
    ], eagerError: true);
    if (_disposed || _ref.read(currentUidProvider) != uid) {
      throw const BillingClientException('account_changed');
    }
    final token = prepared[1] as String;
    final products =
        (prepared[0] as List<ProductDetails>).where((p) => p.id == productId);
    if (products.isEmpty ||
        !await _purchases.buy(products.first, accountToken: token)) {
      throw const BillingClientException('store_unavailable');
    }
  }

  Future<int> restorePurchases() async {
    final token = await _billing.purchaseContext();
    final before = _verifiedCount, failures = _failedCount;
    await _purchases.restorePurchases(accountToken: token);
    await Future<void>.delayed(Duration.zero);
    while (_pending.isNotEmpty) {
      await Future.wait(_pending.toList());
    }
    if (_failedCount != failures) {
      throw const BillingClientException('verification_pending');
    }
    return _verifiedCount - before;
  }

  Future<PromoCodeRedemption> redeemPromoCode(String code) =>
      _promoCodes.redeem(code, _ref.read(currentUidProvider));
}

final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  final service = SubscriptionService(
      ref,
      ref.watch(purchaseRepositoryProvider),
      ref.watch(promoCodeRepositoryProvider),
      ref.watch(billingClientProvider));
  ref.onDispose(service.dispose);
  return service;
});
final entitlementProvider = Provider<Entitlement>((ref) =>
    ref.watch(rawEntitlementProvider).valueOrNull ?? Entitlement.free());
final isPremiumProvider =
    Provider<bool>((ref) => ref.watch(entitlementProvider).isActive);

/// Shared by prefetch, the current paywall and Subscribe. Never persisted.
/// Without a visible paywall, a completed prefetch lives for only 30 seconds.
final subscriptionProductsProvider =
    FutureProvider.autoDispose<List<ProductDetails>>((ref) async {
  ref.watch(currentUidProvider);
  final keepAlive = ref.keepAlive();
  Timer? expiry;
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
    expiry?.cancel();
  });
  try {
    final response =
        await ref.watch(purchaseRepositoryProvider).queryProducts();
    if (response.error != null || response.productDetails.isEmpty) {
      throw const BillingClientException('store_unavailable');
    }
    if (!disposed) {
      expiry = Timer(const Duration(seconds: 30), keepAlive.close);
    }
    return List<ProductDetails>.unmodifiable(response.productDetails);
  } catch (_) {
    keepAlive.close();
    rethrow;
  }
});

/// Only warmed by the paywall. The uid dependency prevents reusing another
/// account's token; the server still verifies every resulting purchase.
final checkoutAccountTokenProvider =
    FutureProvider.autoDispose<String>((ref) async {
  ref.watch(currentUidProvider);
  final pending = ref.keepAlive();
  try {
    return await ref.watch(billingClientProvider).purchaseContext();
  } finally {
    pending.close();
  }
});
