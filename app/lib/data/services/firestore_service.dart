import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cooked_meal_entry.dart';
import '../models/entitlement.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';
import '../models/nutrition_profile.dart';
import '../models/progress_entry.dart';
import '../models/promo_code.dart';
import '../models/shopping_list_item.dart';
import '../models/store_type.dart';
import '../models/weekly_plan.dart';

/// Typed access to Firestore collections. `meals`/`ingredients`/`storeTypes`
/// are public read-only catalog data; the per-user docs live under
/// `users/{uid}` and are read/write only for that uid (see firestore.rules).
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Meal> get meals => _db.collection('meals').withConverter<Meal>(
        fromFirestore: Meal.fromFirestore,
        toFirestore: Meal.toFirestore,
      );

  /// The International Kitchens dishes. A separate collection, not extra
  /// documents in `meals`, so the 1.0 apps that read `meals` never see a
  /// dish they were not built to show.
  CollectionReference<Meal> get worldMeals => _db.collection('world_meals').withConverter<Meal>(
        fromFirestore: Meal.fromFirestore,
        toFirestore: Meal.toFirestore,
      );

  CollectionReference<Ingredient> get worldIngredients =>
      _db.collection('world_ingredients').withConverter<Ingredient>(
            fromFirestore: Ingredient.fromFirestore,
            toFirestore: Ingredient.toFirestore,
          );

  CollectionReference<Ingredient> get ingredients =>
      _db.collection('ingredients').withConverter<Ingredient>(
            fromFirestore: Ingredient.fromFirestore,
            toFirestore: Ingredient.toFirestore,
          );

  CollectionReference<StoreType> get storeTypes =>
      _db.collection('store_types').withConverter<StoreType>(
            fromFirestore: StoreType.fromFirestore,
            toFirestore: StoreType.toFirestore,
          );

  DocumentReference<WeeklyPlan> weeklyPlanDoc(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('weeklyPlan')
      .doc('current')
      .withConverter<WeeklyPlan>(
        fromFirestore: WeeklyPlan.fromFirestore,
        toFirestore: WeeklyPlan.toFirestore,
      );

  DocumentReference<ShoppingList> shoppingListDoc(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('shoppingList')
      .doc('current')
      .withConverter<ShoppingList>(
        fromFirestore: ShoppingList.fromFirestore,
        toFirestore: ShoppingList.toFirestore,
      );

  /// Nullable converter: an absent doc (no profile created yet) reads back
  /// as `null` rather than throwing, since "no profile" is a normal, common
  /// state — not an error.
  DocumentReference<NutritionProfile?> nutritionProfileDoc(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('nutritionProfile')
      .doc('current')
      .withConverter<NutritionProfile?>(
        fromFirestore: NutritionProfile.fromFirestore,
        toFirestore: NutritionProfile.toFirestore,
      );

  /// Nullable converter: no doc yet reads back as `null`, treated the same
  /// as [Entitlement.free] by [SubscriptionService] — a brand-new account
  /// is a free user, not an error state.
  DocumentReference<Entitlement?> subscriptionDoc(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('subscription')
      .doc('current')
      .withConverter<Entitlement?>(
        fromFirestore: Entitlement.fromFirestore,
        toFirestore: Entitlement.toFirestore,
      );

  /// Managed via Firebase console (or a future admin tool), same as meals/
  /// ingredients/store_types — nullable converter since looking up a code
  /// that doesn't exist is a normal "invalid code" outcome, not an error.
  DocumentReference<PromoCode?> promoCodeDoc(String code) =>
      _db.collection('promoCodes').doc(code).withConverter<PromoCode?>(
            fromFirestore: PromoCode.fromFirestore,
            toFirestore: PromoCode.toFirestore,
          );

  /// A per-user marker recording that [code] has already been redeemed by
  /// this account — its mere existence is the signal, so no custom model
  /// is needed for it.
  DocumentReference<Map<String, dynamic>> redeemedPromoCodeDoc(String uid, String code) =>
      _db.collection('users').doc(uid).collection('redeemedPromoCodes').doc(code);

  /// A per-user marker recording that the one-time free trial has already
  /// been claimed by this account — same "existence is the signal" pattern
  /// as [redeemedPromoCodeDoc].
  DocumentReference<Map<String, dynamic>> freeTrialDoc(String uid) =>
      _db.collection('users').doc(uid).collection('freeTrial').doc('current');

  /// Historical progress log — a real multi-doc collection (unlike the
  /// singleton docs above), one document per logged measurement, so it can
  /// grow indefinitely and be queried chronologically.
  CollectionReference<ProgressEntry> progressEntries(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('progressEntries')
      .withConverter<ProgressEntry>(
        fromFirestore: ProgressEntry.fromFirestore,
        toFirestore: ProgressEntry.toFirestore,
      );

  /// A free feature (see the subscription comparison table) — a single doc
  /// holding the list of favorited meal ids, same "singleton doc" shape as
  /// [weeklyPlanDoc]/[shoppingListDoc]. Raw map, not a typed model: the
  /// only field is the id list, so a converter would just add ceremony.
  DocumentReference<Map<String, dynamic>> favoritesDoc(String uid) =>
      _db.collection('users').doc(uid).collection('favorites').doc('current');

  /// "I cooked this" log — a real multi-doc collection like
  /// [progressEntries], since the same meal can be cooked (and rated)
  /// multiple times on different dates.
  CollectionReference<CookedMealEntry> cookedMeals(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('cookedMeals')
      .withConverter<CookedMealEntry>(
        fromFirestore: CookedMealEntry.fromFirestore,
        toFirestore: CookedMealEntry.toFirestore,
      );

  /// What this account agreed to at sign-up. Raw map, same reasoning as
  /// [favoritesDoc]: three flat fields do not earn a model.
  ///
  /// Dates are ISO-8601 strings rather than Timestamps, matching how
  /// [Entitlement] stores `expires_at` — the promo-code work already
  /// established that a date this app compares client-side is a string.
  DocumentReference<Map<String, dynamic>> consentDoc(String uid) =>
      _db.collection('users').doc(uid).collection('consent').doc('current');

  /// How many portions this cook wants recipes shown at. Raw map, same
  /// reasoning as [favoritesDoc]: a household size and a small override
  /// table do not earn a converter.
  DocumentReference<Map<String, dynamic>> portionPreferencesDoc(String uid) =>
      _db.collection('users').doc(uid).collection('preferences').doc('portions');

  /// Every per-user subcollection, for [deleteAllUserData].
  ///
  /// Listed explicitly rather than discovered: Firestore cannot enumerate
  /// subcollections from a client, so a name missing here is data that
  /// silently survives an account deletion. Add to this list whenever a
  /// new per-user collection is introduced.
  static const List<String> userSubcollections = [
    'weeklyPlan',
    'shoppingList',
    'subscription',
    'favorites',
    'nutritionProfile',
    'cookedMeals',
    'progressEntries',
    'redeemedPromoCodes',
    'freeTrial',
    'consent',
    'preferences',
  ];

  /// Wipes everything stored under this account, in one batch per
  /// collection so a partial failure cannot leave half a collection.
  ///
  /// Runs before the Firebase Auth user is deleted, not after: once the
  /// user is gone the security rules stop matching and every remaining
  /// document becomes permanently unreachable, including to the person who
  /// owns it.
  Future<void> deleteAllUserData(String uid) async {
    for (final name in userSubcollections) {
      final snapshot =
          await _db.collection('users').doc(uid).collection(name).get();
      if (snapshot.docs.isEmpty) continue;
      final batch = _db.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }

  /// Records the sign-up agreement. Called once, right after the account
  /// is created, for every route into an account (email, Google, Apple).
  ///
  /// A failure here must never block sign-up: the account exists by this
  /// point, and a user who cannot get past a consent write they already
  /// gave is worse off than one whose record lands a moment late.
  Future<void> recordSignUpConsent({
    required String uid,
    required bool marketingOptIn,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await consentDoc(uid).set({
      'terms_accepted_at': now,
      'marketing_opt_in': marketingOptIn,
      if (marketingOptIn) 'marketing_opt_in_at': now,
    });
  }

  /// How long a waitlist signup is owed.
  ///
  /// The landing page promised 20% off three months or 25% off a year.
  /// Percentages cannot be expressed here: the entitlement grants days,
  /// and percentage discounts only exist as Play promotional offers. 90
  /// days is the yearly promise converted, and it costs the same rather
  /// than more: a quarter off a year means they pay nine months' worth
  /// across twelve, and so does three months free followed by full price.
  static const int waitlistGrantDays = 90;

  /// Grants the waitlist reward if this address is on the list.
  ///
  /// Reads exactly one document, keyed by the lowercased email, which is
  /// all the security rule permits: `get` on your own address, never
  /// `list`. So this cannot be used to discover who else signed up.
  ///
  /// Returns true only when a grant was actually written, so the caller
  /// can tell the person. Does nothing if they are not on the list, or if
  /// they already hold an entitlement: someone who redeemed a promo code
  /// should not have it shortened or overwritten by this.
  Future<bool> grantWaitlistRewardIfOwed({
    required String uid,
    required String? email,
  }) async {
    final address = email?.trim().toLowerCase();
    if (address == null || address.isEmpty) return false;

    final listed = await _db.collection('waitlist').doc(address).get();
    if (!listed.exists) return false;

    final existing = await subscriptionDoc(uid).get();
    if (existing.data() != null) return false;

    final now = DateTime.now().toUtc();
    await subscriptionDoc(uid).set(Entitlement(
      tier: SubscriptionTier.premium,
      expiresAt: now.add(const Duration(days: waitlistGrantDays)),
      willRenew: false,
      source: EntitlementSource.promoCode,
      lastVerifiedAt: now,
    ));
    return true;
  }
}
