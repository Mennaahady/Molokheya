/// Central subscription configuration — product ids, billing-period
/// lengths, and reference pricing. Actual displayed prices are never
/// hardcoded here: they come live from each store's `ProductDetails`
/// (queried via [PurchaseRepository]), so prices can be changed in Google
/// Play Console / App Store Connect without a code change or app update.
/// These ids are the one thing that *does* need to match what's configured
/// in both consoles — change them here if you create the products under
/// different ids.
class SubscriptionConfig {
  SubscriptionConfig._();

  static const String monthlyProductId = 'molokheya_plus_monthly';
  static const String yearlyProductId = 'molokheya_plus_yearly';

  static const Set<String> allProductIds = {monthlyProductId, yearlyProductId};

  /// Used only to estimate an expiry date client-side between restores
  /// (see SubscriptionService) — the store is always the source of truth
  /// for actual renewal/expiry once a restore or fresh purchase reconciles.
  static const Duration monthlyPeriod = Duration(days: 30);
  static const Duration yearlyPeriod = Duration(days: 365);

  /// The one-time free trial granted directly (not billed) via
  /// SubscriptionService.startFreeTrial — see that method's docs for why
  /// this doesn't auto-convert to a paid subscription the way a real
  /// store-configured introductory offer would.
  static const Duration freeTrialPeriod = Duration(days: 7);

  /// Suggested defaults for the store consoles — informational only, never
  /// shown to the user directly (the UI always reads the live localized
  /// price from ProductDetails instead).
  static const double referenceMonthlyPriceEgp = 79;
  static const double referenceYearlyPriceEgp = 699;

  /// Not read by the app itself — the Terms of Service and Privacy Policy
  /// are shown in-app (see lib/features/legal/) so they're always readable
  /// without needing a hosted page. Both app stores additionally require a
  /// *publicly reachable URL* to enter in their console (see
  /// docs/STORE_SUBMISSION.md, "Privacy policy" section) — fill these in,
  /// purely for your own reference when filling out those forms, once the
  /// same content is also hosted somewhere (e.g. Firebase Hosting).
  static const String termsOfServiceUrl = '';
  static const String privacyPolicyUrl = '';

  /// Standard platform subscription-management pages (not app-specific —
  /// each store routes the signed-in user to their own subscriptions list).
  static const String googlePlaySubscriptionsUrl = 'https://play.google.com/store/account/subscriptions';
  static const String appStoreSubscriptionsUrl = 'https://apps.apple.com/account/subscriptions';
}
