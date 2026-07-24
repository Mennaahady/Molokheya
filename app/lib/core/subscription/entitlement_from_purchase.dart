import '../../data/models/entitlement.dart';
import 'subscription_config.dart';

/// Pure conversion from a completed purchase's raw fields to the
/// [Entitlement] that should be persisted — kept separate from
/// [SubscriptionService] (which supplies these fields from a real
/// [PurchaseDetails]) so the actual decision logic is testable without any
/// platform channel or Firestore involved.
///
/// [transactionDateMillis] is the store's transaction timestamp as a
/// string of milliseconds-since-epoch (as [PurchaseDetails.transactionDate]
/// provides it); falls back to "now" when absent or unparseable, since a
/// purchase update always represents a purchase that just happened.
Entitlement entitlementFromPurchase({
  required String productId,
  required String? transactionDateMillis,
  required EntitlementSource source,
}) {
  final isYearly = productId == SubscriptionConfig.yearlyProductId;
  final period = isYearly ? BillingPeriod.yearly : BillingPeriod.monthly;
  final periodDuration = isYearly ? SubscriptionConfig.yearlyPeriod : SubscriptionConfig.monthlyPeriod;

  final transactionMillis = int.tryParse(transactionDateMillis ?? '');
  final purchaseDate =
      transactionMillis != null ? DateTime.fromMillisecondsSinceEpoch(transactionMillis) : DateTime.now();

  return Entitlement(
    tier: SubscriptionTier.premium,
    billingPeriod: period,
    expiresAt: purchaseDate.add(periodDuration),
    willRenew: true,
    source: source,
    productId: productId,
    lastVerifiedAt: DateTime.now(),
  );
}
