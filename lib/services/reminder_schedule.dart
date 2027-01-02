import '../models/habit.dart';
import '../utils/dates.dart';

/// Fixed daily water reminder times. Nothing between 7:30 PM and 7 AM.
const _times = [
  (7, 0), // Wake-up
  (9, 0), // Mid-morning
  (11, 30), // Before lunch
  (13, 30), // Mid-afternoon
  (15, 30), // Late afternoon
  (17, 30), // Early evening
  (19, 30), // Dinner
];

// shortcut: water reminders stop if the app isn't opened for four days. iOS
// keeps at most 64 pending notifications per app, and habits need some.
const _daysAhead = 4;

const _firstId = 100;

/// Every id a water reminder can have, including those of older versions.
final reminderIds = [for (var i = 0; i < 7 * _times.length; i++) _firstId + i];

/// How long after a drink reminders stay quiet.
const quietAfterDrink = Duration(hours: 1);

typedef Reminder = ({int id, int slot, DateTime time});

/// The hours of the night nothing rings, in minutes after midnight. They may
/// go past midnight.
typedef Quiet = ({int from, int until});

bool isQuiet(Quiet? quiet, int minutes) => switch (quiet) {
  null => false,
  (:final from, :final until) when from > until =>
    minutes >= from || minutes < until,
  (:final from, :final until) => minutes >= from && minutes < until,
};

/// [time], or the end of the quiet hours it falls in.
DateTime afterQuiet(Quiet? quiet, DateTime time) {
  final minutes = time.hour * 60 + time.minute;
  if (!isQuiet(quiet, minutes)) return time;
  final (:from, :until) = quiet!;
  final nextDay = from > until && minutes >= from;
  return DateTime(
    time.year,
    time.month,
    time.day + (nextDay ? 1 : 0),
    0,
    until,
  );
}

/// When water reminders ring on [date], without those in the quiet hours.
List<DateTime> waterTimes(DateTime date, {Quiet? quiet}) => [
  for (final (hour, minute) in _times)
    if (!isQuiet(quiet, hour * 60 + minute))
      DateTime(date.year, date.month, date.day, hour, minute),
];

/// Water reminders still to come over the next days, in local time. Each has
/// a date, rather than repeating daily, so that a single one can be skipped.
/// [timesFor] replaces the usual times on days it returns a list: the night is
/// for drinking while fasting, so [quiet] does not count there.
List<Reminder> upcomingReminders(
  DateTime now, {
  DateTime? lastDrink,
  List<DateTime>? Function(DateTime date)? timesFor,
  Quiet? quiet,
}) {
  final result = <Reminder>[];
  // From yesterday, whose last reminder can fall after midnight.
  for (var day = -1; day < _daysAhead; day++) {
    final date = addDays(now, day);
    final dayNumber =
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final times = timesFor?.call(date) ?? waterTimes(date, quiet: quiet);
    for (final (slot, time) in times.indexed) {
      if (!time.isAfter(now)) continue;
      if (lastDrink != null &&
          !time.isBefore(lastDrink) &&
          time.difference(lastDrink) <= quietAfterDrink) {
        continue;
      }
      result.add((
        id: _firstId + (dayNumber % 7) * _times.length + slot,
        slot: slot,
        time: time,
      ));
    }
  }
  return result;
}

const _firstHabitId = 200;
const _maxHabitReminders = 28;

final habitReminderIds = [
  for (var i = 0; i < _maxHabitReminders; i++) _firstHabitId + i,
];

/// [day] is the one it is about: one that waited for the quiet hours to end
/// rings a day later.
typedef HabitReminder = ({
  int id,
  String habit,
  String name,
  DateTime day,
  DateTime time,
});

/// The next habit reminders in order of time, up to two weeks ahead. Habits
/// in [doneToday] are skipped for today. One in the [quiet] hours waits until
/// they end.
///
/// shortcut: opening the app between midnight and the end of the quiet hours
/// drops what was waiting from the evening before.
List<HabitReminder> upcomingHabitReminders(
  List<Habit> habits,
  Set<String> doneToday,
  DateTime now, {
  Quiet? quiet,
}) {
  final all = <({String habit, String name, DateTime day, DateTime time})>[
    for (final habit in habits)
      if (habit.reminderMinutes case final minutes? when !habit.archived)
        for (var day = 0; day < 14; day++)
          if (habit.isDueOn(addDays(now, day)) &&
              !(day == 0 && doneToday.contains(habit.id)))
            (
              habit: habit.id,
              name: habit.name,
              day: addDays(now, day),
              time: afterQuiet(
                quiet,
                DateTime(now.year, now.month, now.day + day, 0, minutes),
              ),
            ),
  ];
  final upcoming = all.where((r) => r.time.isAfter(now)).toList()
    ..sort((a, b) => a.time.compareTo(b.time));
  return [
    for (final (i, r) in upcoming.take(_maxHabitReminders).indexed)
      (
        id: _firstHabitId + i,
        habit: r.habit,
        name: r.name,
        day: r.day,
        time: r.time,
      ),
  ];
}

/// shortcut: three days, because of the same limit of 64 as above. They are
/// topped up whenever the app opens.
const fastReminderDays = 3;
const fastReminderIds = [310, 311, 312, 313, 314, 315];

typedef FastReminder = ({int id, bool iftar, DateTime time, DateTime until});
