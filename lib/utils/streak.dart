import '../models/habit.dart';
import 'dates.dart';

/// Days in a row a habit was done, or weeks in a row for a "3 times a week"
/// habit. Days off don't count against it, and neither does a period that
/// isn't over yet. [done] holds [dateKey]s.
int currentStreak(Habit habit, Set<String> done, DateTime today) {
  if (done.isEmpty) return 0;
  final oldest = done.reduce((a, b) => a.compareTo(b) < 0 ? a : b);
  var streak = 0;

  if (habit.isWeekly) {
    final thisWeek = sundayOf(today);
    for (var week = thisWeek; ; week = addDays(week, -7)) {
      if (dateKey(addDays(week, 6)).compareTo(oldest) < 0) return streak;
      final times = [
        for (var d = 0; d < 7; d++)
          if (done.contains(dateKey(addDays(week, d)))) d,
      ].length;
      if (times >= habit.weeklyTarget) {
        streak++;
      } else if (week != thisWeek) {
        return streak;
      }
    }
  }

  for (var day = addDays(today, 0); ; day = addDays(day, -1)) {
    final key = dateKey(day);
    if (key.compareTo(oldest) < 0) return streak;
    if (done.contains(key)) {
      streak++;
    } else if (habit.isDueOn(day) && !isSameDay(day, today)) {
      return streak;
    }
  }
}
