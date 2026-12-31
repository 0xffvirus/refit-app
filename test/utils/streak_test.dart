import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/services/reminder_schedule.dart';
import 'package:habit_game/utils/streak.dart';

void main() {
  final today = DateTime(2026, 12, 31); // Thursday

  Habit habit({int weekdays = 127, int weekly = 0, int? reminder}) => Habit(
    id: 'h',
    name: 'Read',
    sortOrder: 0,
    createdAt: today,
    weekdays: weekdays,
    weeklyTarget: weekly,
    reminderMinutes: reminder,
  );

  test('counts days, and today is not missed until it is over', () {
    expect(currentStreak(habit(), {}, today), 0);
    final done = {'2026-12-28', '2026-12-29', '2026-12-30'};
    expect(currentStreak(habit(), done, today), 3);
    expect(currentStreak(habit(), {...done, '2026-12-31'}, today), 4);
    expect(currentStreak(habit(), {'2026-12-28', '2026-12-30'}, today), 1);
    expect(currentStreak(habit(), {'2026-12-28'}, today), 0);
  });

  test('days off do not break a streak', () {
    // Sunday, Tuesday, Thursday.
    final h = habit(weekdays: 1 | 1 << 2 | 1 << 4);
    expect(
      currentStreak(h, {'2026-12-24', '2026-12-27', '2026-12-29'}, today),
      3,
    );
    expect(currentStreak(h, {'2026-12-24', '2026-12-29'}, today), 1);
  });

  test('weekly habits count weeks', () {
    final h = habit(weekly: 2);
    final lastWeeks = {'2026-12-14', '2026-12-16', '2026-12-20', '2026-12-26'};
    expect(currentStreak(h, lastWeeks, today), 2);
    expect(
      currentStreak(h, {...lastWeeks, '2026-12-28', '2026-12-29'}, today),
      3,
    );
    expect(currentStreak(h, {'2026-12-14', '2026-12-16'}, today), 0);
  });

  test('habit reminders skip days off and what is already done', () {
    final now = DateTime(2026, 12, 31, 9);
    final h = habit(weekdays: 1 << 4 | 1 << 5, reminder: 20 * 60 + 30);
    expect(upcomingHabitReminders([h], {}, now).map((r) => r.time).take(2), [
      DateTime(2026, 12, 31, 20, 30),
      DateTime(2027, 1, 1, 20, 30),
    ]);
    expect(
      upcomingHabitReminders([h], {'h'}, now).first.time,
      DateTime(2027, 1, 1, 20, 30),
    );
    expect(
      upcomingHabitReminders([h.copyWith(archived: true)], {}, now),
      isEmpty,
    );
    // iOS drops anything past 64 pending; water uses up to 35 of them.
    expect(
      upcomingHabitReminders(List.filled(5, habit(reminder: 600)), {}, now),
      hasLength(28),
    );
  });
}
