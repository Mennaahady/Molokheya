import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/services/auth_service.dart';

/// Asks for a store rating once, after the person has had a good time.
///
/// An empty rating costs installs, and asking too early costs ratings, so the
/// ask waits for three "good moments" worth of points: cooking a meal counts
/// two, adding a meal to the plan counts one. A guest is never asked (they
/// have not committed to the app yet). The prompt is shown at most once per
/// install; the store decides whether it actually appears.
///
/// Every method swallows its errors: a rating prompt must never break the app.
abstract class ReviewLauncher {
  Future<bool> isAvailable();
  Future<void> request();
}

class StoreReviewLauncher implements ReviewLauncher {
  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();
  @override
  Future<void> request() => InAppReview.instance.requestReview();
}

class ReviewPrompt {
  static const pointsKey = 'review_points_v1';
  static const askedKey = 'review_asked_v1';
  static const threshold = 5;
  static const cookedPoints = 2;
  static const plannedPoints = 1;

  final Future<SharedPreferences> Function() _prefs;
  final ReviewLauncher _launcher;
  final bool Function() _isGuest;

  ReviewPrompt({
    Future<SharedPreferences> Function()? prefs,
    ReviewLauncher? launcher,
    bool Function()? isGuest,
  })  : _prefs = prefs ?? SharedPreferences.getInstance,
        _launcher = launcher ?? StoreReviewLauncher(),
        _isGuest = isGuest ?? (() => false);

  Future<void> noteCooked() => _note(cookedPoints);
  Future<void> notePlanned() => _note(plannedPoints);

  Future<void> _note(int points) async {
    try {
      final prefs = await _prefs();
      if (prefs.getBool(askedKey) == true) return;
      final total = (prefs.getInt(pointsKey) ?? 0) + points;
      await prefs.setInt(pointsKey, total);
      if (total < threshold || _isGuest()) return;
      if (!await _launcher.isAvailable()) return;
      // Marked before asking, so a crash or a slow store can never ask twice.
      await prefs.setBool(askedKey, true);
      await _launcher.request();
    } catch (error) {
      debugPrint('review prompt skipped: $error');
    }
  }
}

final reviewPromptProvider = Provider<ReviewPrompt>(
  (ref) => ReviewPrompt(isGuest: () => ref.read(isGuestProvider)),
);
