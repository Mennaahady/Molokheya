import 'package:cloud_firestore/cloud_firestore.dart';

/// Free vs paid — deliberately just two tiers so gating stays a single
/// boolean check ([Entitlement.isActive]) everywhere in the app rather
/// than a matrix of feature flags.
enum SubscriptionTier { free, premium }

SubscriptionTier subscriptionTierFromId(String id) => SubscriptionTier.values
    .firstWhere((t) => t.name == id, orElse: () => SubscriptionTier.free);

enum BillingPeriod { monthly, yearly }

BillingPeriod? billingPeriodFromId(String? id) {
  if (id == null) return null;
  return BillingPeriod.values
      .firstWhere((p) => p.name == id, orElse: () => BillingPeriod.monthly);
}

/// Which store (or non-store mechanism) last verified this entitlement —
/// kept for support/debugging (e.g. telling a Play purchase apart from a
/// redeemed promo code), never used for any gating decision itself.
enum EntitlementSource { none, googlePlay, appStore, promoCode, freeTrial }

EntitlementSource entitlementSourceFromId(String? id) {
  switch (id) {
    case 'google_play':
      return EntitlementSource.googlePlay;
    case 'app_store':
      return EntitlementSource.appStore;
    case 'promo_code':
      return EntitlementSource.promoCode;
    case 'free_trial':
      return EntitlementSource.freeTrial;
    default:
      return EntitlementSource.none;
  }
}

String entitlementSourceToId(EntitlementSource source) => switch (source) {
      EntitlementSource.none => 'none',
      EntitlementSource.googlePlay => 'google_play',
      EntitlementSource.appStore => 'app_store',
      EntitlementSource.promoCode => 'promo_code',
      EntitlementSource.freeTrial => 'free_trial',
    };

/// The one piece of state every premium-feature check reads. Lives at
/// `users/{uid}/verifiedSubscription/current` (see SubscriptionRepository) — the
/// same per-account singleton-doc pattern as weeklyPlan/shoppingList/
/// nutritionProfile, which is what makes it work offline: Firestore's own
/// client cache serves the last-verified value the moment the stream is
/// watched, with no extra caching layer needed here.
///
/// [isActive] is the single gating check the rest of the app should use —
/// true only while tier is premium AND (no known expiry yet, e.g.
/// immediately after a fresh purchase, OR the expiry hasn't passed). A
/// lapsed premium user keeps [tier] as premium in history but reads as not
/// active once expired; their tier only resets to [SubscriptionTier.free]
/// on the next successful restore/verification, since the app itself
/// should never guess a downgrade — it should reflect the store on the
/// next chance it gets to check, and until then a hard expiry-date check is
/// enough to stop granting premium access without deleting anything.
class Entitlement {
  final SubscriptionTier tier;
  final BillingPeriod? billingPeriod;
  final DateTime? expiresAt;
  final bool willRenew;
  final EntitlementSource source;
  final String? productId;
  final DateTime lastVerifiedAt;

  const Entitlement({
    required this.tier,
    this.billingPeriod,
    this.expiresAt,
    this.willRenew = false,
    this.source = EntitlementSource.none,
    this.productId,
    required this.lastVerifiedAt,
  });

  static Entitlement free() =>
      Entitlement(tier: SubscriptionTier.free, lastVerifiedAt: DateTime.now());

  bool get isActive {
    if (tier != SubscriptionTier.premium) return false;
    final expiry = expiresAt;
    if (expiry == null) return false;
    return expiry.isAfter(DateTime.now());
  }

  factory Entitlement.fromJson(Map<String, dynamic> json) => Entitlement(
        tier: json['verification_version'] == 1
            ? subscriptionTierFromId(json['tier'] as String? ?? 'free')
            : SubscriptionTier.free,
        billingPeriod: billingPeriodFromId(json['billing_period'] as String?),
        expiresAt: json['expires_at'] != null
            ? DateTime.tryParse(json['expires_at'] as String)
            : null,
        willRenew: json['will_renew'] as bool? ?? false,
        source: entitlementSourceFromId(json['source'] as String?),
        productId: json['product_id'] as String?,
        lastVerifiedAt:
            DateTime.tryParse(json['last_verified_at'] as String? ?? '') ??
                DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'verification_version': 1,
        'tier': tier.name,
        'billing_period': billingPeriod?.name,
        'expires_at': expiresAt?.toIso8601String(),
        'will_renew': willRenew,
        'source': entitlementSourceToId(source),
        'product_id': productId,
        'last_verified_at': lastVerifiedAt.toIso8601String(),
      };

  static Entitlement? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data();
    if (data == null) return null;
    return Entitlement.fromJson(data);
  }

  static Map<String, dynamic> toFirestore(
          Entitlement? entitlement, SetOptions? options) =>
      entitlement?.toJson() ?? {};
}
