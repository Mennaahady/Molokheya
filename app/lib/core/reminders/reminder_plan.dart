/// What to remind people of, and when. Pure Dart, no platform code, so every
/// rule below is covered by unit tests rather than by waiting for 8:30 pm.
///
/// The service that actually talks to Android and iOS takes the list this
/// returns, cancels everything already scheduled, and schedules exactly this.
/// Nothing is ever left over from an earlier plan.
library;

/// The three reminders, in the order their notification ids are numbered.
/// Do not reorder: the index is part of the id.
enum ReminderKind {
  /// "Hungry and no idea what to cook?" Opens Home and starts Surprise me.
  idea,

  /// "What did you cook today?" Opens Home, where the check mark is.
  cookedLog,

  /// "Add your progress." Weekly, Plus only. Opens the Profile tab.
  progress,
}

/// A time of day with no date and no time zone. Reminders fire at this local
/// time wherever the phone is.
class ReminderTime {
  final int hour;
  final int minute;

  const ReminderTime(this.hour, this.minute)
      : assert(hour >= 0 && hour < 24),
        assert(minute >= 0 && minute < 60);

  factory ReminderTime.fromMinutes(int minutesOfDay) {
    final clamped = minutesOfDay.clamp(0, 24 * 60 - 1);
    return ReminderTime(clamped ~/ 60, clamped % 60);
  }

  int get minutesOfDay => hour * 60 + minute;

  @override
  bool operator ==(Object other) =>
      other is ReminderTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => minutesOfDay;

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class ReminderConfig {
  final bool enabled;
  final ReminderTime time;

  const ReminderConfig({required this.enabled, required this.time});

  ReminderConfig copyWith({bool? enabled, ReminderTime? time}) =>
      ReminderConfig(enabled: enabled ?? this.enabled, time: time ?? this.time);

  @override
  bool operator ==(Object other) =>
      other is ReminderConfig && other.enabled == enabled && other.time == time;

  @override
  int get hashCode => Object.hash(enabled, time);
}

class ReminderSettings {
  final ReminderConfig idea;
  final ReminderConfig cookedLog;
  final ReminderConfig progress;

  const ReminderSettings({
    required this.idea,
    required this.cookedLog,
    required this.progress,
  });

  /// Reminders are automatic, subject to the phone's notification permission.
  /// The times are the ones agreed
  /// on 2026-10-14: a mid-afternoon idea, an evening log prompt and a Friday
  /// morning weigh-in.
  static const defaults = ReminderSettings(
    idea: ReminderConfig(enabled: true, time: ReminderTime(13, 30)),
    cookedLog: ReminderConfig(enabled: true, time: ReminderTime(20, 30)),
    progress: ReminderConfig(enabled: true, time: ReminderTime(10, 0)),
  );

  ReminderConfig of(ReminderKind kind) => switch (kind) {
        ReminderKind.idea => idea,
        ReminderKind.cookedLog => cookedLog,
        ReminderKind.progress => progress,
      };

  ReminderSettings with_(ReminderKind kind, ReminderConfig config) =>
      switch (kind) {
        ReminderKind.idea => ReminderSettings(
            idea: config, cookedLog: cookedLog, progress: progress),
        ReminderKind.cookedLog =>
          ReminderSettings(idea: idea, cookedLog: config, progress: progress),
        ReminderKind.progress =>
          ReminderSettings(idea: idea, cookedLog: cookedLog, progress: config),
      };

  bool get anyEnabled => idea.enabled || cookedLog.enabled || progress.enabled;

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.idea == idea &&
      other.cookedLog == cookedLog &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(idea, cookedLog, progress);
}

/// One notification to schedule.
class PlannedReminder {
  /// Stable for a given day and kind: yyyymmdd * 10 + kind index. Fits in the
  /// 32-bit id both platforms take.
  final int id;
  final ReminderKind kind;

  /// Local wall-clock time. The service turns this into a zoned time.
  final DateTime at;

  /// The in-app route the tap opens.
  final String route;

  const PlannedReminder({
    required this.id,
    required this.kind,
    required this.at,
    required this.route,
  });

  @override
  String toString() => 'PlannedReminder($kind at $at -> $route)';
}

/// How many days ahead are scheduled on every plan.
///
/// This is the whole "stop pestering people who left" rule. A plan is rebuilt
/// every time the app opens, so someone who stops opening it runs out of
/// reminders after a week and then hears nothing, with no server involved.
const int reminderHorizonDays = 7;

/// The most reminders that may land on one day.
const int reminderMaxPerDay = 2;

const _routes = <ReminderKind, String>{
  ReminderKind.idea: '/home?surprise=1',
  ReminderKind.cookedLog: '/home',
  ReminderKind.progress: '/nutrition',
};

/// When two reminders would exceed the daily cap, the earlier entry wins.
const _priority = <ReminderKind>[
  ReminderKind.progress,
  ReminderKind.cookedLog,
  ReminderKind.idea,
];

/// A progress entry within this many days of a Friday means that Friday's
/// weigh-in nudge is not needed.
const int _progressQuietDays = 7;

int reminderIdFor(DateTime day, ReminderKind kind) =>
    (day.year * 10000 + day.month * 100 + day.day) * 10 + kind.index;

/// Builds the plan.
///
/// [cookedLoggedToday] is true when a cooked meal is already logged for
/// [now]'s date, which removes today's idea and cooked-log reminders.
/// [lastProgressAt] is the date of the latest progress entry, if any.
/// [progressEligible] is true only for a Plus member with a nutrition
/// profile, because that is where progress lives.
List<PlannedReminder> buildReminderPlan({
  required DateTime now,
  required ReminderSettings settings,
  required bool cookedLoggedToday,
  required DateTime? lastProgressAt,
  required bool progressEligible,
  int horizonDays = reminderHorizonDays,
  int maxPerDay = reminderMaxPerDay,
}) {
  final plan = <PlannedReminder>[];

  for (var offset = 0; offset < horizonDays; offset++) {
    // Built from components, so a daylight saving change moves the day and
    // not the wall-clock time.
    final day = DateTime(now.year, now.month, now.day + offset);
    final candidates = <PlannedReminder>[];

    PlannedReminder? candidateFor(ReminderKind kind) {
      final config = settings.of(kind);
      if (!config.enabled) return null;
      final at = DateTime(
          day.year, day.month, day.day, config.time.hour, config.time.minute);
      if (!at.isAfter(now)) return null;
      return PlannedReminder(
        id: reminderIdFor(day, kind),
        kind: kind,
        at: at,
        route: _routes[kind]!,
      );
    }

    for (final kind in _priority) {
      if (kind == ReminderKind.progress) {
        if (!progressEligible || day.weekday != DateTime.friday) continue;
        final candidate = candidateFor(kind);
        if (candidate == null) continue;
        final recent = lastProgressAt != null &&
            candidate.at.difference(lastProgressAt).inDays < _progressQuietDays;
        if (!recent) candidates.add(candidate);
        continue;
      }

      if (offset == 0 && cookedLoggedToday) continue;
      final candidate = candidateFor(kind);
      if (candidate != null) candidates.add(candidate);
    }

    // _priority already put the more important reminders first.
    plan.addAll(candidates.take(maxPerDay));
  }

  plan.sort((a, b) => a.at.compareTo(b.at));
  return plan;
}
