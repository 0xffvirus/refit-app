import '../../models/habit.dart';
import '../../utils/dates.dart';

enum AskKind { letter, ramadan, start, week, plan, water, habit, workout, meal }

/// One question of the day.
class Ask {
  final AskKind kind;
  final Habit? habit;
  final String? meal;

  const Ask(this.kind, {this.habit, this.meal});

  String get id => habit?.id ?? meal ?? kind.name;
}

/// A question that waits for its time.
typedef Coming = ({Ask ask, DateTime at});

typedef DayPlan = ({List<Ask> now, List<Coming> later});

/// When each meal is asked about: from the first hour until the second.
const _mealHours = {
  'breakfast': (8, 11),
  'lunch': (13, 16),
  'dinner': (19, 23),
};

/// What to ask now, in order, and what comes later in the day.
///
/// [again] holds what was put off: the time to ask again, or null for not
/// today. [undone] are the habits still to do. [iftar] is set on a day that is
/// fasted. [letter] is when a coach, or somebody coached, wrote, and [plan] when
/// there is another number to eat by. [week] is when there is no week of
/// training yet, and [workout] when today has one that is not done.
///
/// Of a part that is hidden nothing is needed, so it is not asked about.
DayPlan planDay({
  required DateTime now,
  required DateTime today,
  required DateTime? iftar,
  required bool hasHabits,
  required List<Habit> undone,
  required bool needsWater,
  required Set<String> mealsLogged,
  bool letter = false,
  bool ramadan = false,
  bool plan = false,
  bool week = false,
  bool workout = false,
  Map<String, DateTime?> again = const {},
}) {
  final asks = <Ask>[];
  final later = <Coming>[];
  // After midnight nobody is asked anything, except on a night of fasting.
  final night = iftar == null && now.hour < 4;
  final morning = DateTime(now.year, now.month, now.day, 7);

  void add(Ask ask, [DateTime? from]) {
    if (again.containsKey(ask.id)) {
      final at = again[ask.id];
      if (at == null) return;
      from = at;
    } else if (night && (from == null || from.isBefore(morning))) {
      from = morning;
    }
    if (from != null && from.isAfter(now)) {
      later.add((ask: ask, at: from));
    } else {
      asks.add(ask);
    }
  }

  if (letter) add(const Ask(AskKind.letter));
  if (ramadan) add(const Ask(AskKind.ramadan));
  if (!hasHabits) add(const Ask(AskKind.start));
  if (week) add(const Ask(AskKind.week));
  if (plan) add(const Ask(AskKind.plan));
  if (needsWater) add(const Ask(AskKind.water), iftar);
  for (final habit in undone) {
    final minutes = habit.reminderMinutes;
    add(
      Ask(AskKind.habit, habit: habit),
      minutes == null
          ? null
          : DateTime(today.year, today.month, today.day, 0, minutes),
    );
  }
  if (workout) add(const Ask(AskKind.workout));

  if (iftar != null) {
    if (!mealsLogged.contains('iftar')) {
      add(const Ask(AskKind.meal, meal: 'iftar'), iftar);
    }
  } else {
    for (final MapEntry(key: meal, value: (from, until))
        in _mealHours.entries) {
      if (now.hour >= until || mealsLogged.contains(meal)) continue;
      add(
        Ask(AskKind.meal, meal: meal),
        DateTime(now.year, now.month, now.day, from),
      );
    }
  }
  later.sort((a, b) => a.at.compareTo(b.at));
  return (now: asks, later: later);
}

/// Late enough for him to nod off.
bool isLate(DateTime now) => now.hour >= 22 || now.hour < 4;

/// When to ask again about something answered or put off at [now], on the half
/// hour. Null when the day is nearly over.
DateTime? askAgainAt(DateTime now, {int minutes = 120}) {
  final at = DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    (now.minute + minutes) ~/ 30 * 30,
  );
  return isSameDay(at, now) && at.hour < 23 ? at : null;
}
