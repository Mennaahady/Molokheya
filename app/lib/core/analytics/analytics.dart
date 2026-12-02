import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The app's own usage events, so a drop-off can be seen: how many people
/// open the app, choose a language, start an account, open a meal, build a
/// week, see Molokheya+. Firebase collects first_open and session_start on
/// its own; these are the steps in between.
///
/// Rules this file keeps:
///
/// * **No personal data in an event.** No email, name, uid, search text, meal
///   names typed by the user or any free text. Parameters are short fixed
///   values (a language code, a method name, a meal id).
/// * **Analytics never breaks the app.** A failed or unavailable analytics
///   call is swallowed: it must not block a sign-in or a tap, and tests run
///   without Firebase.
/// * The event names are constants below, so a typo cannot create a second,
///   quietly different event.
abstract class AnalyticsEvents {
  static const languageChosen = 'language_chosen';
  static const guestStarted = 'guest_started';
  static const signUpStarted = 'sign_up_started';
  static const signUpDone = 'sign_up_done'; // built-in 'sign_up' is also logged
  static const signInDone = 'sign_in_done';
  static const accountLinked = 'account_linked';
  static const mealOpened = 'meal_opened';
  static const planMealAdded = 'plan_meal_added';
  static const planGenerated = 'plan_generated';
  static const weekFilled = 'week_filled'; // the one-tap starter week, 1.0.2
  static const shoppingListOpened = 'shopping_list_opened';
  static const plusOpened = 'plus_opened';
  static const promoRedeemed = 'promo_redeemed';
  static const purchaseStarted = 'purchase_started';
  static const assistantOpened = 'assistant_opened';
}

/// Where events go. A real sink in the app, a recording fake in tests.
abstract class AnalyticsSink {
  Future<void> log(String name, Map<String, Object> parameters);
}

class FirebaseAnalyticsSink implements AnalyticsSink {
  @override
  Future<void> log(String name, Map<String, Object> parameters) =>
      FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters.isEmpty ? null : parameters,
      );
}

class Analytics {
  final AnalyticsSink _sink;
  const Analytics(this._sink);

  /// Fire and forget. Never throws, never awaits the network.
  void log(String name, [Map<String, Object> parameters = const {}]) {
    try {
      unawaited(_sink.log(name, parameters).catchError((Object _) {}));
    } catch (_) {
      // Firebase not initialised (tests) or the platform call failed.
    }
  }
}

final analyticsSinkProvider = Provider<AnalyticsSink>((ref) => FirebaseAnalyticsSink());

final analyticsProvider = Provider<Analytics>((ref) => Analytics(ref.watch(analyticsSinkProvider)));

/// A route location turned into a name that groups every visit to the same
/// screen: no query, no ids. `/meal/koshari?x=1` becomes `/meal`.
String screenNameForLocation(String location) {
  final path = Uri.tryParse(location)?.path ?? location;
  final parts = path.split('/').where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '/';
  return '/${parts.first}';
}
