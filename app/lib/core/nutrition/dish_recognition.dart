import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Photo recognition of a dish is switched OFF.
///
/// The screen and the whole flow behind this switch are built and tested, but
/// the recognizer that would answer is not connected: it needs a server-side
/// function to hold a model key, which in turn needs a paid plan, a consent
/// screen, and privacy declarations that have not been made. Until all of
/// that exists, no build can reach a camera button for this feature, and no
/// photo can leave the phone because of it.
///
/// Turning it on is a deliberate change, not a flag flip: connect a real
/// [DishRecognition], add the consent screen, and update the App Privacy
/// answers, `PrivacyInfo.xcprivacy`, the privacy policy and the review notes
/// in the same commit, as the cooked-photo handoff warns. See
/// docs/superpowers/specs/2026-10-23-dish-photo-design.md.
const bool kDishPhotoEnabled = false;

/// One dish the recognizer thinks a photo shows. [mealId] is always an id
/// from our own catalogue; the recognizer never invents a dish and never
/// returns a calorie figure. The calories shown are the ones we computed.
class DishMatch {
  final String mealId;

  /// 0 to 1, as the recognizer reports it. Used only to order the choices:
  /// the screen never shows it as a percentage or treats it as certainty.
  final double confidence;

  const DishMatch({required this.mealId, required this.confidence});
}

/// Looks at a photo and says which catalogue dishes it might be.
///
/// An implementation receives the camera original. It must re-encode it to
/// strip location data before the bytes go anywhere (see
/// `processCookedPhoto`), and must not keep the photo.
abstract class DishRecognition {
  Future<List<DishMatch>> recognize(Uint8List photo);
}

/// The recognizer could not run: no connection, a limit reached, the feature
/// switched off, or no recognizer connected. The caller falls back to the
/// manual search, and nothing is lost.
class DishRecognitionUnavailable implements Exception {
  const DishRecognitionUnavailable();

  @override
  String toString() => 'DishRecognitionUnavailable';
}

/// What is wired in until a real recognizer exists: always unavailable.
class UnavailableDishRecognition implements DishRecognition {
  const UnavailableDishRecognition();

  @override
  Future<List<DishMatch>> recognize(Uint8List photo) => throw const DishRecognitionUnavailable();
}

/// The best three choices for the screen: only dishes we actually have,
/// each at most once, the most confident first.
///
/// A recognizer is not trusted to stay inside the catalogue, so anything
/// whose id is not in [knownMealIds] is dropped here, whatever it was.
List<DishMatch> topDishMatches(List<DishMatch> raw, Set<String> knownMealIds, {int limit = 3}) {
  final seen = <String>{};
  final kept = [
    for (final match in raw)
      if (knownMealIds.contains(match.mealId) && seen.add(match.mealId)) match,
  ]..sort((a, b) => b.confidence.compareTo(a.confidence));
  return kept.take(limit).toList();
}

final dishPhotoEnabledProvider = Provider<bool>((ref) => kDishPhotoEnabled);

final dishRecognitionProvider = Provider<DishRecognition>((ref) => const UnavailableDishRecognition());

/// Asks the person for a photo: the camera original, or null if they backed
/// out or the permission was denied. Separate from recognition so a test can
/// supply bytes without a camera.
typedef DishPhotoSource = Future<Uint8List?> Function();

final dishPhotoSourceProvider = Provider<DishPhotoSource>((ref) {
  return () async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        // Same rules as the cooked-photo picker: no plugin resizing, which has
        // a history of rotating photos wrongly, and no metadata requested.
        requestFullMetadata: false,
      );
      return await picked?.readAsBytes();
    } catch (_) {
      // A denied camera permission surfaces as an exception. Nothing broke.
      return null;
    }
  };
});
