import '../../data/models/entitlement.dart';

/// Pure computation of the entitlement after a successful promo-code
/// redemption — kept separate from [SubscriptionService] so the "extend
/// vs. fresh-grant" decision is testable without Firestore/transactions
/// involved.
///
/// A still-active premium entitlement gets [grantsDays] added on top of
/// its current expiry (a bonus/loyalty extension); anyone else (free, or
/// lapsed) gets a fresh grant of [grantsDays] starting now. Billing
/// period/auto-renew are left as whatever they already were — a promo
/// redemption never implies a real recurring subscription.
Entitlement entitlementAfterPromoRedemption({
  required Entitlement current,
  required int grantsDays,
  DateTime? now,
}) {
  final effectiveNow = now ?? DateTime.now();
  final currentExpiry = current.expiresAt;
  // Deliberately not current.isActive: that getter checks the real wall
  // clock, which would silently ignore a custom `now` passed in here (and
  // make this function's result depend on when the test/call actually
  // runs rather than the `now` it was given).
  final isCurrentlyActive =
      current.tier == SubscriptionTier.premium && (currentExpiry == null || currentExpiry.isAfter(effectiveNow));
  final baseExpiry = (isCurrentlyActive && currentExpiry != null) ? currentExpiry : effectiveNow;

  return Entitlement(
    tier: SubscriptionTier.premium,
    billingPeriod: current.billingPeriod,
    expiresAt: baseExpiry.add(Duration(days: grantsDays)),
    willRenew: current.willRenew,
    source: EntitlementSource.promoCode,
    productId: current.productId,
    lastVerifiedAt: effectiveNow,
  );
}
