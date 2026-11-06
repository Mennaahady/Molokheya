import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/reminders/reminder_plan.dart';

// Wednesday 14 October 2026. Friday is the 16th. Written as a fixed local
// date so nothing here depends on the day the tests run.
final _wednesdayMorning = DateTime(2026, 10, 14, 9, 0);

ReminderSettings _on({
  bool idea = false,
  bool cookedLog = false,
  bool progress = false,
}) =>
    ReminderSettings(
      idea: ReminderSettings.defaults.idea.copyWith(enabled: idea),
      cookedLog:
          ReminderSettings.defaults.cookedLog.copyWith(enabled: cookedLog),
      progress: ReminderSettings.defaults.progress.copyWith(enabled: progress),
    );

List<PlannedReminder> _plan({
  DateTime? now,
  required ReminderSettings settings,
  bool cookedLoggedToday = false,
  DateTime? lastProgressAt,
  bool progressEligible = true,
}) =>
    buildReminderPlan(
      now: now ?? _wednesdayMorning,
      settings: settings,
      cookedLoggedToday: cookedLoggedToday,
      lastProgressAt: lastProgressAt,
      progressEligible: progressEligible,
    );

void main() {
  group('defaults', () {
    test('automatic defaults produce a schedule within the daily cap', () {
      expect(ReminderSettings.defaults.anyEnabled, isTrue);
      expect(_plan(settings: ReminderSettings.defaults),
          hasLength(2 * reminderHorizonDays));
    });

    test('the agreed default times', () {
      expect(ReminderSettings.defaults.idea.time, const ReminderTime(13, 30));
      expect(
          ReminderSettings.defaults.cookedLog.time, const ReminderTime(20, 30));
      expect(
          ReminderSettings.defaults.progress.time, const ReminderTime(10, 0));
    });
  });

  group('daily reminders', () {
    test('one a day for the whole week when a single daily reminder is on', () {
      final plan = _plan(settings: _on(cookedLog: true));
      expect(plan, hasLength(reminderHorizonDays));
      expect(plan.every((r) => r.kind == ReminderKind.cookedLog), isTrue);
      expect(plan.first.at, DateTime(2026, 10, 14, 20, 30));
      expect(plan.last.at, DateTime(2026, 10, 20, 20, 30));
    });

    test('a time that has already passed today is not scheduled', () {
      final afternoon = DateTime(2026, 10, 14, 14, 0);
      final plan = _plan(now: afternoon, settings: _on(idea: true));
      expect(plan, hasLength(reminderHorizonDays - 1));
      expect(plan.first.at, DateTime(2026, 10, 15, 13, 30));
    });

    test('a meal already logged today removes today only', () {
      final plan = _plan(
        settings: _on(idea: true, cookedLog: true),
        cookedLoggedToday: true,
      );
      expect(plan.where((r) => r.at.day == 14), isEmpty);
      expect(plan.where((r) => r.at.day == 15), hasLength(2));
      expect(plan, hasLength(2 * (reminderHorizonDays - 1)));
    });

    test('a changed time is respected', () {
      final settings = _on(cookedLog: true).with_(
        ReminderKind.cookedLog,
        const ReminderConfig(enabled: true, time: ReminderTime(22, 15)),
      );
      final plan = _plan(settings: settings);
      expect(plan.first.at, DateTime(2026, 10, 14, 22, 15));
    });
  });

  group('weekly progress', () {
    test('falls only on a Friday', () {
      final plan = _plan(settings: _on(progress: true));
      expect(plan, hasLength(1));
      expect(plan.single.at, DateTime(2026, 10, 16, 10, 0));
      expect(plan.single.at.weekday, DateTime.friday);
      expect(plan.single.route, '/nutrition');
    });

    test('is never scheduled for someone who is not Plus with a profile', () {
      final plan =
          _plan(settings: _on(progress: true), progressEligible: false);
      expect(plan, isEmpty);
    });

    test('is skipped when progress was added within the last week', () {
      final threeDaysAgo = DateTime(2026, 10, 11, 9, 0);
      final plan =
          _plan(settings: _on(progress: true), lastProgressAt: threeDaysAgo);
      expect(plan, isEmpty);
    });

    test('comes back once the last entry is a week old', () {
      final tenDaysAgo = DateTime(2026, 10, 4, 9, 0);
      final plan =
          _plan(settings: _on(progress: true), lastProgressAt: tenDaysAgo);
      expect(plan, hasLength(1));
    });

    test('logging a meal today does not cancel the weekly progress nudge', () {
      final plan =
          _plan(settings: _on(progress: true), cookedLoggedToday: true);
      expect(plan, hasLength(1));
    });
  });

  group('the daily cap', () {
    test('never more than two on any day', () {
      final plan =
          _plan(settings: _on(idea: true, cookedLog: true, progress: true));
      final perDay = <int, int>{};
      for (final r in plan) {
        perDay.update(r.at.day, (n) => n + 1, ifAbsent: () => 1);
      }
      expect(perDay.values.every((n) => n <= reminderMaxPerDay), isTrue);
    });

    test('on a Friday the idea nudge is the one that gives way', () {
      final plan =
          _plan(settings: _on(idea: true, cookedLog: true, progress: true));
      final friday =
          plan.where((r) => r.at.day == 16).map((r) => r.kind).toSet();
      expect(friday, {ReminderKind.progress, ReminderKind.cookedLog});
    });

    test('the other days keep both daily reminders', () {
      final plan =
          _plan(settings: _on(idea: true, cookedLog: true, progress: true));
      expect(plan.where((r) => r.at.day == 15), hasLength(2));
    });
  });

  group('window and ids', () {
    test('nothing is scheduled past the horizon', () {
      final plan = _plan(settings: _on(idea: true, cookedLog: true));
      final lastAllowed = DateTime(2026, 10, 20, 23, 59);
      expect(plan.every((r) => !r.at.isAfter(lastAllowed)), isTrue);
    });

    test('every id in a plan is unique', () {
      final plan =
          _plan(settings: _on(idea: true, cookedLog: true, progress: true));
      expect(plan.map((r) => r.id).toSet(), hasLength(plan.length));
    });

    test('ids are stable for a given day and kind', () {
      expect(reminderIdFor(DateTime(2026, 10, 14), ReminderKind.cookedLog),
          202610141);
      expect(
          reminderIdFor(DateTime(2026, 10, 14), ReminderKind.idea), 202610140);
      expect(reminderIdFor(DateTime(2026, 10, 14), ReminderKind.progress),
          202610142);
    });

    test('ids fit in a signed 32-bit integer', () {
      final largest =
          reminderIdFor(DateTime(2099, 12, 31), ReminderKind.progress);
      expect(largest, lessThan(2147483647));
    });

    test('the plan is sorted by time', () {
      final plan =
          _plan(settings: _on(idea: true, cookedLog: true, progress: true));
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].at.isBefore(plan[i - 1].at), isFalse);
      }
    });

    test('the idea reminder opens Surprise me', () {
      final plan = _plan(settings: _on(idea: true));
      expect(plan.first.route, '/home?surprise=1');
    });
  });

  group('ReminderTime', () {
    test('round trips through minutes of the day', () {
      const t = ReminderTime(20, 30);
      expect(ReminderTime.fromMinutes(t.minutesOfDay), t);
    });

    test('clamps rather than wrapping', () {
      expect(ReminderTime.fromMinutes(-5), const ReminderTime(0, 0));
      expect(ReminderTime.fromMinutes(99999), const ReminderTime(23, 59));
    });
  });
}
