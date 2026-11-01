# Reviewed visual references

References are separated by the test host operating system (`windows`, `macos`). These are Flutter widget-test renders, not native-device screenshots. Flutter documents that custom fonts can render differently between host systems: https://api.flutter.dev/flutter/flutter_test/matchesGoldenFile.html

The tests use Flutter 3.47.5 and bundled IBM Plex Sans Arabic/Material fonts. English and Arabic comparisons cover widths 320, 375 and 768. Both platforms keep the exact default pixel comparison; there is no relaxed tolerance or automatic baseline approval.

Review all new rendered images before adding a platform's references. CI preserves failures for diagnosis but never updates committed references automatically. The Windows references were already reviewed locally; Mac references must be reviewed from the cloud test output before acceptance.

The six Mac references were reviewed from cloud run 41285203764 on 1 November 2026. Layout, spacing, brand prices and Arabic directionality match the intended design. `macos/review.json` records the source commit and image checksums. All ten Windows accessibility/visual checks passed after separating the reference folders.
