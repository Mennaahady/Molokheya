import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../data/models/entitlement.dart';
import '../../data/repositories/free_trial_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/repositories/promo_code_repository.dart';
import '../../data/repositories/purchase_repository.dart';
import '../../data/repositories/subscription_repository.dart';
import 'entitlement_after_promo_redemption.dart';
import 'entitlement_for_free_trial.dart';
import 'entitlement_from_purchase.dart';
import 'subscription_config.dart';

/// The one place purchase results turn into an [Entitlement] and get
/// persisted — every premium-feature check elsewhere reads
/// [isPremiumProvider] instead of touching [PurchaseRepository] or
/// [SubscriptionRepository] directly, so there's exactly one code path
/// that can grant premium access.
///
/// Subscribes to [PurchaseRepository.purchaseStream] once, for the whole
/// app session (see [subscriptionServiceProvider] and where it's read in
/// app.dart) — every purchase/restore update, on any screen, flows through
/// [_onPurchaseUpdate] and updates the same Firestore-backed entitlement
/// doc that [entitlementProvider] watches, which is what makes "notify the
/// UI instantly" work: it's just a stream, not a manual refresh.
class SubscriptionService {
  final Ref _ref;
  final PurchaseRepository _purchases;
  final SubscriptionRepository _repository;
  final PromoCodeRepository _promoCodes;
  final FreeTrialRepository _freeTrial;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  SubscriptionService(this._ref, this._purchases, this._repository, this._promoCodes, this._freeTrial) {
    _subscription = _purchases.purchaseStream.listen(_onPurchaseUpdate, onError: (_) {});
  }

  void dispose() => _subscription?.cancel();

  EntitlementSource _currentSource() {
    if (kIsWeb) return EntitlementSource.none;
    return Platform.isIOS ? EntitlementSource.appStore : EntitlementSource.googlePlay;
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    final uid = _ref.read(currentUidProvider);

    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final entitlement = entitlementFromPurchase(
            productId: purchase.productID,
            transactionDateMillis: purchase.transactionDate,
            source: _currentSource(),
          );
          await _repository.save(uid, entitlement);
          break;
        case PurchaseStatus.error:
        case PurchaseStatus.canceled:
        case PurchaseStatus.pending:
          break;
      }
      await _purchases.completePurchase(purchase);
    }
  }

  Future<void> buyMonthly() => _buy(SubscriptionConfig.monthlyProductId);

  Future<void> buyYearly() => _buy(SubscriptionConfig.yearlyProductId);

  Future<void> _buy(String productId) async {
    final response = await _purchases.queryProducts();
    final matches = response.productDetails.where((p) => p.id == productId);
    if (matches.isEmpty) {
      throw StateError('Product $productId was not returned by the store — check it is configured '
          'and active in Google Play Console / App Store Connect.');
    }
    await _purchases.buy(matches.first);
  }

  Future<void> restorePurchases() => _purchases.restorePurchases();

  /// Redeems a promo/discount code — grants or extends premium directly
  /// (see [PromoCodeRepository] for why this doesn't touch real store
  /// pricing) and persists the result the same way a purchase would, so
  /// the UI updates instantly either way. The returned [PromoCodeRedemption]
  /// carries [PromoCodeRedemption.grantsDays] on success, so callers can
  /// tell the user how many days they just got without a second lookup.
  Future<PromoCodeRedemption> redeemPromoCode(String code) async {
    final uid = _ref.read(currentUidProvider);
    final redemption = await _promoCodes.redeem(code, uid);
    if (redemption.result != PromoCodeRedemptionResult.success) {
      return redemption;
    }

    final current = _ref.read(entitlementProvider);
    final updated = entitlementAfterPromoRedemption(current: current, grantsDays: redemption.grantsDays!);
    await _repository.save(uid, updated);
    return redemption;
  }

  /// Starts the one-time free trial — a fixed 7 days of premium granted
  /// directly, with no billing involved at all (see
  /// [entitlementForFreeTrial]). Returns false without changing anything
  /// if this account has already claimed a trial before; true if this
  /// call is the one that granted it.
  ///
  /// This is deliberately not the same thing as a real store "introductory
  /// offer"/free-trial-then-auto-bill: that requires configuring a trial
  /// period on the product itself in Google Play Console / App Store
  /// Connect, which then bills the user automatically once the trial ends
  /// — something only the store can do, not this app. What this grants is
  /// a no-strings preview that simply expires; continuing past it means
  /// subscribing for real.
  Future<bool> startFreeTrial() async {
    final uid = _ref.read(currentUidProvider);
    final claimed = await _freeTrial.claim(uid);
    if (!claimed) return false;

    await _repository.save(uid, entitlementForFreeTrial());
    return true;
  }
}

final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  final service = SubscriptionService(
    ref,
    ref.watch(purchaseRepositoryProvider),
    ref.watch(subscriptionRepositoryProvider),
    ref.watch(promoCodeRepositoryProvider),
    ref.watch(freeTrialRepositoryProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Whether this account has ever claimed the free trial — used only to
/// decide whether to show the trial offer at all; claiming itself always
/// goes through [SubscriptionService.startFreeTrial].
final hasClaimedFreeTrialProvider = StreamProvider<bool>((ref) {
  final uid = ref.watch(currentUidProvider);
  return ref.watch(freeTrialRepositoryProvider).hasClaimed(uid);
});

/// The entitlement the rest of the app should read — a brand-new account
/// (no doc yet) reads as [Entitlement.free], never an error state.
final entitlementProvider = Provider<Entitlement>((ref) {
  return ref.watch(rawEntitlementProvider).valueOrNull ?? Entitlement.free();
});

/// The single boolean every premium-feature check should use.
final isPremiumProvider = Provider<bool>((ref) => ref.watch(entitlementProvider).isActive);

/// Live store product details (price, currency, title) for the monthly and
/// yearly plans — queried fresh each time the subscription screen is
/// opened, so a price change in Google Play Console / App Store Connect
/// shows up with no app update needed.
final subscriptionProductsProvider = FutureProvider<List<ProductDetails>>((ref) async {
  final response = await ref.watch(purchaseRepositoryProvider).queryProducts();
  return response.productDetails;
});
