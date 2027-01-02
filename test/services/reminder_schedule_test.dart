import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/services/notification_service.dart';
import 'package:habit_game/services/reminder_schedule.dart';

void main() {
  test('an answer knows which day it is about', () {
    expect(aboutHabit('h'), (habit: 'h', day: null));
    expect(aboutHabit(''), (habit: '', day: null));
    expect(aboutHabit('h|2026-12-31'), (
      habit: 'h',
      day: DateTime(2026, 12, 31, 12),
    ));
  });

  test('covers the coming days at local times, with unique ids', () {
    final reminders = upcomingReminders(DateTime(2026, 12, 31, 6));

    expect(reminders, hasLength(28));
    expect(reminders.first.time, DateTime(2026, 12, 31, 7));
    expect(reminders.last.time, DateTime(2027, 1, 3, 19, 30));
    final ids = reminders.map((r) => r.id).toSet();
    expect(ids, hasLength(28));
    expect(reminderIds, containsAll(ids));
  });

  test('a reminder keeps its id on later days, so it can be cancelled', () {
    int idOf(DateTime now, DateTime time) =>
        upcomingReminders(now).firstWhere((r) => r.time == time).id;

    final target = DateTime(2027, 1, 2, 9);
    expect(
      idOf(DateTime(2026, 12, 31, 6), target),
      idOf(DateTime(2027, 1, 1, 12), target),
    );
  });

  test('past times are left out', () {
    final reminders = upcomingReminders(DateTime(2026, 12, 31, 20));
    expect(reminders.first.time, DateTime(2027, 1, 1, 7));
  });

  test('a drink silences only the next hour', () {
    final now = DateTime(2026, 12, 31, 8, 30);
    final times = upcomingReminders(now, lastDrink: now).map((r) => r.time);
    expect(times, isNot(contains(DateTime(2026, 12, 31, 9))));
    expect(times, contains(DateTime(2026, 12, 31, 11, 30)));
    expect(times, contains(DateTime(2027, 1, 1, 9)));
  });

  group('quiet hours', () {
    const night = (from: 22 * 60 + 30, until: 9 * 60 + 15);

    test('may go past midnight', () {
      expect(isQuiet(night, 22 * 60 + 29), isFalse);
      expect(isQuiet(night, 22 * 60 + 30), isTrue);
      expect(isQuiet(night, 0), isTrue);
      expect(isQuiet(night, 9 * 60 + 15), isFalse);
      expect(isQuiet((from: 60, until: 120), 60), isTrue);
      expect(isQuiet((from: 60, until: 120), 120), isFalse);
      expect(isQuiet(null, 0), isFalse);
    });

    test('drop water, but not on a day with times of its own', () {
      final now = DateTime(2026, 12, 31, 6);
      final times = upcomingReminders(now, quiet: night).map((r) => r.time);
      expect(times.first, DateTime(2026, 12, 31, 11, 30));
      final own = DateTime(2026, 12, 31, 23);
      expect(
        upcomingReminders(
          now,
          quiet: night,
          timesFor: (d) => d.day == 31 ? [own] : const [],
        ).single.time,
        own,
      );
    });

    test('keep a habit until they end', () {
      Habit at(String id, int minutes) => Habit(
        id: id,
        name: id,
        sortOrder: 0,
        createdAt: DateTime(2026),
        reminderMinutes: minutes,
      );
      final reminders = upcomingHabitReminders(
        [at('late', 23 * 60), at('early', 5 * 60), at('noon', 12 * 60)],
        const {},
        DateTime(2026, 12, 31, 8),
        quiet: night,
      );
      expect(
        [for (final r in reminders.take(4)) (r.name, r.day.day, r.time)],
        [
          ('early', 31, DateTime(2026, 12, 31, 9, 15)),
          ('noon', 31, DateTime(2026, 12, 31, 12)),
          // It is still about the evening before.
          ('late', 31, DateTime(2027, 1, 1, 9, 15)),
          ('early', 1, DateTime(2027, 1, 1, 9, 15)),
        ],
      );
    });
  });
}
