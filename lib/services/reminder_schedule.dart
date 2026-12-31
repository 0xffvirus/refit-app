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

// shortcut: reminders stop if the app isn't opened for a week. iOS keeps at
// most 64 pending notifications per app; lower this when other reminders are
// added.
const _daysAhead = 7;

const _firstId = 100;

/// Every id a water reminder can have, including those of older versions.
final reminderIds = [
  for (var i = 0; i < _daysAhead * _times.length; i++) _firstId + i,
];

/// How long after a drink reminders stay quiet.
const quietAfterDrink = Duration(hours: 1);

typedef Reminder = ({int id, int slot, DateTime time});

/// Reminders still to come over the next week, in local time. Each has a
/// date, rather than repeating daily, so that a single one can be skipped.
List<Reminder> upcomingReminders(DateTime now, {DateTime? lastDrink}) {
  final result = <Reminder>[];
  for (var day = 0; day < _daysAhead; day++) {
    final date = DateTime.utc(now.year, now.month, now.day + day);
    final dayNumber = date.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    for (final (slot, (hour, minute)) in _times.indexed) {
      final time = DateTime(date.year, date.month, date.day, hour, minute);
      if (!time.isAfter(now)) continue;
      if (lastDrink != null &&
          !time.isBefore(lastDrink) &&
          time.difference(lastDrink) <= quietAfterDrink) {
        continue;
      }
      result.add((
        id: _firstId + (dayNumber % _daysAhead) * _times.length + slot,
        slot: slot,
        time: time,
      ));
    }
  }
  return result;
}
