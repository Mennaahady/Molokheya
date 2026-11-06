# Automatic Reminders Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans for this small, sequential change. Steps use checkbox syntax.

**Goal:** Schedule eligible reminders automatically after sign-in, without an in-app notification toggle.

**Architecture:** Keep local notification scheduling and current reminder times. Ask the OS for permission once per installation after sign-in. Keep permission separate from the app schedule; a denied/revoked permission must not erase that schedule or repeatedly prompt. Settings displays the actual permission state and a system-settings link.

**Tech Stack:** Flutter, Riverpod, SharedPreferences, flutter_local_notifications.

**Spec:** The user's request on 6 November 2026: notifications should be automatic rather than controlled by a toggle. This is a specific, small behavior change. Android/iOS permission cannot be bypassed.

## Constraints and review focus

- Start from billing-worker b482138 (build 25); preserve paused Spark edits and older checkouts.
- Keep EN/AR and RTL, existing times, two-per-day cap, seven-day horizon and Plus/profile eligibility.
- Never block app access after permission denial. Never auto-open system settings.
- Preserve stored times; migrate old disabled app toggles to automatic scheduling while respecting OS permission.
- Permission requests must not repeat after denial, resume, account changes or concurrent calls.
- Sign-out must cancel pending reminders and prevent delayed scheduling from recreating them.
- No deployment, store access, billing changes or new dependencies.

## Task: Automatic reminders

- [x] Run existing focused reminder tests as baseline.
- [x] Add failing tests for automatic defaults and legacy preference migration.
- [x] Add permission coordinator tests: grant, denial, restart, concurrent calls and unsupported platforms.
- [x] Implement automatic defaults/restoration and one-time permission request.
- [x] Wire activation after sign-in and serialize sign-out cancellation with scheduling.
- [x] Replace switches with reminder times, current permission status and system-settings access in EN/AR.
- [x] Update existing reminder tests for the new policy; run focused tests, full regression and analysis.
- [x] Review the diff and record evidence and remaining native-device limits.

## Verification and handoff

- Existing reminder baseline: 34 passed.
- New automatic-default regressions first failed on the old off-by-default behavior, then passed after implementation.
- Permission regressions first identified the missing requestPermissionOnce API, then passed after implementation.
- Focused reminder and bilingual large-text UI suite: 44 passed; native method-channel queue/disposal regressions: 2 passed.
- Full Flutter regression: 685 passed (`automatic-reminders-full-tests.log` in the task evidence directory).
- Whole-app analysis: no issues (`automatic-reminders-analysis.log`).
- Independent code review found no blockers. Its lifecycle coverage request is covered by automatic_reminder_lifecycle_test.dart.
- Minor review note: sign-out during an already-started OS permission check may still allow that dialog to appear. Mounted/disposal guards prevent recreating reminders afterward.
- Native Android/iOS permission dialogs and timed notification delivery were not exercised on a physical device in this change. This is a source change for the next mobile build, not a change to an already-installed closed-test binary.
- No live configuration, billing plan or store release was changed. Existing paused Spark and Google sign-in work were preserved.
