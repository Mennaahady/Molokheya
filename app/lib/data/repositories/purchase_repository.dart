import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/subscription/subscription_config.dart';

/// Thin wrapper around [InAppPurchase.instance] — the only file in this
/// app that talks to Google Play Billing / Apple In-App Purchase directly.
/// [SubscriptionService] is the only caller; nothing else should import
/// `package:in_app_purchase` or reason about [PurchaseDetails] directly, so
/// purchase logic stays out of the UI and out of every individual
/// premium-feature widget.
///
/// `in_app_purchase` has no web platform implementation — on web,
/// [InAppPurchase.instance] itself throws (`LateInitializationError`), not
/// just individual calls. Every method here checks [kIsWeb] *before* ever
/// touching that getter, so the app degrades to "no purchases available"
/// on web instead of crashing at startup. This matters for this project
/// specifically: web is the only preview surface on this dev machine (no
/// Android emulator / iOS simulator), so the whole app must keep working
/// there even though real billing never will.
class PurchaseRepository {
  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    return InAppPurchase.instance.isAvailable();
  }

  /// Queries both product ids at once — whichever the caller ends up
  /// buying, the price shown always comes from here (live from the store),
  /// never hardcoded in the app.
  Future<ProductDetailsResponse> queryProducts() async {
    if (kIsWeb) {
      return ProductDetailsResponse(
          productDetails: const [],
          notFoundIDs: SubscriptionConfig.allProductIds.toList());
    }
    return InAppPurchase.instance
        .queryProductDetails(SubscriptionConfig.allProductIds);
  }

  Stream<List<PurchaseDetails>> get purchaseStream {
    if (kIsWeb) return const Stream.empty();
    return InAppPurchase.instance.purchaseStream;
  }

  Future<bool> buy(ProductDetails product, {String? accountToken}) async {
    if (kIsWeb) return false;
    final param = PurchaseParam(
        productDetails: product, applicationUserName: accountToken);
    // Subscriptions are modeled as non-consumables in this package: once
    // granted, a purchase isn't "consumed" — it's just active until it
    // expires or is cancelled.
    return InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases({String? accountToken}) async {
    if (kIsWeb) return;
    await InAppPurchase.instance
        .restorePurchases(applicationUserName: accountToken);
  }

  /// Must be called for every [PurchaseDetails] once SubscriptionService has
  /// recorded it — required by both platforms to finalize the transaction,
  /// only after authoritative verification and delivery.
  Future<void> completePurchase(PurchaseDetails purchase) async {
    if (kIsWeb) return;
    if (purchase.pendingCompletePurchase) {
      await InAppPurchase.instance.completePurchase(purchase);
    }
  }
}

final purchaseRepositoryProvider =
    Provider<PurchaseRepository>((ref) => PurchaseRepository());
