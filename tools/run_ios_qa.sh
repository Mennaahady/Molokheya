#!/usr/bin/env bash
set -euo pipefail
test "${FIRESTORE_EMULATOR_HOST:-}" = "127.0.0.1:8080"
test "${FIREBASE_AUTH_EMULATOR_HOST:-}" = "127.0.0.1:9099"
test "${FIREBASE_STORAGE_EMULATOR_HOST:-}" = "127.0.0.1:9199"
test -n "${IOS_QA_UDID:-}"
node qa/seed-local.js
cd app
flutter drive --driver=test_driver/ios_qa_driver.dart \
  --target=integration_test/launch_smoke_test.dart \
  --debug --no-dds -d "$IOS_QA_UDID" \
  --dart-define=QA_EMULATOR_HOST=127.0.0.1
