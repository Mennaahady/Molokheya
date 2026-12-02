import 'package:flutter/foundation.dart';

/// Whether this build may offer codes that unlock Molokheya+ (promo codes and
/// friend invites).
///
/// Not on iPhone: App Store guideline 3.1.1 allows nothing but In-App Purchase
/// to unlock paid features, and Apple rejected build 22 for the code box.
bool get codeUnlocksAllowed =>
    kIsWeb || defaultTargetPlatform != TargetPlatform.iOS;
