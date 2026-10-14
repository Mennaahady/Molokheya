# Reminders: local notifications on Android and iOS

Approved by Menna on 2026-10-14 ("yes go with the defaults"). Ships as build 18.

## Goal

Pull people back into the habit without feeling like spam: log what you
cooked, add progress, and an idea when they are hungry and undecided. Works
the same on Android and iOS.

## Decisions

1. **Local notifications only.** Scheduled on the phone with
   `flutter_local_notifications`. No server, no FCM, no APNs key, nothing
   leaves the device, so neither store's privacy answers change.
2. **Off until the user opts in.** The permission prompt comes from the
   Settings switch, never at launch.
3. **Three reminders**, each with its own switch. Times are fixed at the
   defaults below. A time picker was built and then removed on 2026-10-14
   after the first iPhone test: a bare "13:30" beside each switch read as
   confusing and nobody asked to change it.

   | Reminder | Default | Skipped when | Opens |
   |---|---|---|---|
   | Hungry, no idea what to cook | 13:30 daily | a cooked meal is logged today | `/home?surprise=1`, which starts "Surprise me" |
   | What did you cook today | 20:30 daily | a cooked meal is logged today | `/home` |
   | Add your progress | Friday 10:00 | not Plus, no profile, or progress added in the last 7 days | `/nutrition` |

4. **At most two a day.** Priority when more than two fall on one day:
   progress, then cooked-log, then the idea nudge.
5. **Rolling 7-day window.** Every app open and every relevant change
   cancels all reminders and schedules the next 7 days. A user who stops
   opening the app hears nothing after a week.
6. **Ramadan:** not handled yet. With fixed times, the 13:30 idea nudge
   falls in fasting hours, so an automatic Ramadan shift is the next piece
   of work, or the time picker has to come back.

## Parts

- `lib/core/reminders/reminder_plan.dart`: pure function. Given now, the
  settings and what the user has logged, returns exactly what to schedule.
  Unit tested; no platform code.
- `lib/core/reminders/reminder_settings.dart`: the three switches and times,
  persisted in shared preferences.
- `lib/core/reminders/notification_service.dart`: wraps the plugin: init,
  permission, cancel, schedule, tap routing.
- `lib/core/reminders/reminder_scheduler.dart`: watches settings, cooked
  log, progress, entitlement and language, and reschedules.
- Settings screen: a Reminders section with one switch per reminder, plus a "send a test reminder" action
  so the setup can be checked on a real phone.
- Android: POST_NOTIFICATIONS, boot persistence, inexact alarms only (no
  SCHEDULE_EXACT_ALARM, so no Play policy review), monochrome small icon,
  core library desugaring.
- iOS: no new capability. AppDelegate sets the notification center delegate
  so a reminder can show while the app is open.

## Not in this change

Remote push, per-day scheduling, automatic Ramadan timing, snooze actions.

## Verification

Plan logic by unit tests. Android on the emulator via the alarm and
notification dumps. iOS compiles on Codemagic `ios-build-only`; behaviour is
checked on Menna's iPhone through TestFlight, because there is no iOS runtime
here.
