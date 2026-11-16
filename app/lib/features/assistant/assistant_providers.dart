import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/locale_controller.dart';
import '../../core/subscription/subscription_service.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/services/auth_service.dart';
import 'assistant_client.dart';
import 'assistant_consent.dart';
import 'assistant_controller.dart';
import 'assistant_report.dart';
import 'assistant_snapshot.dart';

/// Empty (the default) means the assistant is off: no button, no requests.
/// Set at build time: `--dart-define=ASSISTANT_URL=https://...`.
const String kAssistantUrl = String.fromEnvironment('ASSISTANT_URL');

/// Off for a guest: the assistant Worker refuses anonymous tokens (see
/// AuthService.signInAsGuest), so the button would only lead to an error.
/// It appears as soon as the guest makes a real account.
final assistantEnabledProvider = Provider<bool>(
    (ref) => kAssistantUrl.isNotEmpty && !ref.watch(isGuestProvider));

/// Whether this account may ask about its plan. The server decides for real
/// (it reads the entitlement itself); this only decides what the panel says.
final assistantIsPlusProvider = Provider<bool>((ref) => ref.watch(isPremiumProvider));

final assistantTransportProvider = Provider<AssistantTransport>((ref) {
  return AssistantClient(
    baseUrl: kAssistantUrl,
    tokenProvider: ({required bool forceRefresh}) async =>
        FirebaseAuth.instance.currentUser?.getIdToken(forceRefresh),
  );
});

final assistantReportSinkProvider =
    Provider<AssistantReportSink>((ref) => FirestoreAssistantReportSink());

final assistantConsentStoreProvider =
    Provider<AssistantConsentStore>((ref) => PrefsAssistantConsentStore());

/// The user's one-time yes to sending messages to the AI service. Rebuilt
/// per account, so a different person on the same device is asked again.
final assistantConsentProvider =
    StateNotifierProvider<AssistantConsentController, AssistantConsentState>((ref) {
  final uid = ref.watch(currentUserProvider.select((user) => user.valueOrNull?.uid));
  return AssistantConsentController(
    store: ref.watch(assistantConsentStoreProvider),
    uid: uid ?? '',
  );
});

final assistantControllerProvider =
    StateNotifierProvider<AssistantController, AssistantState>((ref) {
  // Watching the uid makes a new controller (an empty conversation) when a
  // different account signs in on the same device.
  ref.watch(currentUserProvider.select((user) => user.valueOrNull?.uid));

  return AssistantController(
    hasConsent: () => ref.read(assistantConsentProvider) == AssistantConsentState.granted,
    transport: ref.watch(assistantTransportProvider),
    locale: () => ref.read(localeControllerProvider)?.languageCode ?? 'en',
    snapshot: () {
      // Sent for every signed-in account: a free account's first questions have every feature.
      // The Worker decides whether to use it.
      final plan = ref.read(weeklyPlanProvider).valueOrNull;
      // Every kitchen: a plan can hold Italian, Mexican, Asian or Lebanese
      // dishes, and a dish missing here would reach the assistant as a raw id
      // with no calories.
      final meals = ref.read(allMealsProvider).valueOrNull ?? ref.read(mealsProvider).valueOrNull;
      if (plan == null || meals == null) return null;
      final profile = ref.read(nutritionProfileProvider).valueOrNull;
      return buildAssistantSnapshot(
        plan: plan,
        mealsById: {for (final meal in meals) meal.id: meal},
        targets: profile?.targets,
        languageCode: ref.read(localeControllerProvider)?.languageCode ?? 'en',
        now: DateTime.now(),
      );
    },
  );
});
