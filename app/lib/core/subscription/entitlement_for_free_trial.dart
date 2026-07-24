import '../../data/models/entitlement.dart';
import 'subscription_config.dart';

/// The entitlement granted by starting a free trial — a fixed
/// [SubscriptionConfig.freeTrialPeriod] from now, with no billing period
/// and no auto-renew, since nothing is actually being billed. It simply
/// expires on its own; continuing past it means subscribing for real.
Entitlement entitlementForFreeTrial({DateTime? now}) {
  final effectiveNow = now ?? DateTime.now();
  return Entitlement(
    tier: SubscriptionTier.premium,
    expiresAt: effectiveNow.add(SubscriptionConfig.freeTrialPeriod),
    willRenew: false,
    source: EntitlementSource.freeTrial,
    lastVerifiedAt: effectiveNow,
  );
}
