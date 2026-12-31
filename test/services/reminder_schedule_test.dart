import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/services/reminder_schedule.dart';

void main() {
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
}
