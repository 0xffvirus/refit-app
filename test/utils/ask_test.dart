import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/screens/today/ask.dart';

void main() {
  final day = DateTime(2027, 1, 1);
  DateTime at(int hour, [int minute = 0]) => DateTime(2027, 1, 1, hour, minute);
  Habit habit(String id, [int? reminder]) => Habit(
    id: id,
    name: id,
    sortOrder: 0,
    createdAt: DateTime(2026),
    reminderMinutes: reminder,
  );

  DayPlan plan(
    DateTime now, {
    DateTime? iftar,
    List<Habit> undone = const [],
    bool needsWater = true,
    Set<String> meals = const {},
    Map<String, DateTime?> again = const {},
  }) => planDay(
    now: now,
    today: day,
    iftar: iftar,
    hasHabits: true,
    undone: undone,
    needsWater: needsWater,
    mealsLogged: meals,
    again: again,
  );
  List<String> now(DayPlan p) => [for (final a in p.now) a.id];
  List<(String, DateTime)> later(DayPlan p) => [
    for (final c in p.later) (c.ask.id, c.at),
  ];

  test('a letter comes before everything', () {
    final p = planDay(
      now: at(9),
      today: day,
      iftar: null,
      hasHabits: true,
      undone: const [],
      needsWater: true,
      mealsLogged: const {},
      again: const {},
      letter: true,
    );
    expect(now(p).first, 'letter');
  });

  test('a new number of the plan is said before the day is asked about', () {
    final p = planDay(
      now: at(9),
      today: day,
      iftar: null,
      hasHabits: true,
      undone: const [],
      needsWater: true,
      mealsLogged: const {},
      again: const {},
      plan: true,
    );
    expect(now(p), ['plan', 'water', 'breakfast']);
  });

  test('asks about what is due, and lists the rest by time', () {
    final p = plan(at(9), undone: [habit('walk', 18 * 60), habit('read')]);
    expect(now(p), ['water', 'read', 'breakfast']);
    expect(later(p), [('lunch', at(13)), ('walk', at(18)), ('dinner', at(19))]);
  });

  test('the workout comes after the habits, and making a week comes first', () {
    DayPlan training({bool week = false, bool workout = false}) => planDay(
      now: at(9),
      today: day,
      iftar: null,
      hasHabits: true,
      undone: [habit('read')],
      needsWater: false,
      mealsLogged: const {},
      week: week,
      workout: workout,
    );
    expect(now(training(workout: true)), ['read', 'workout', 'breakfast']);
    expect(now(training(week: true)), ['week', 'read', 'breakfast']);
  });

  test('a meal is not asked about once logged or once its time is over', () {
    expect(now(plan(at(14), needsWater: false, meals: {'lunch'})), isEmpty);
    expect(now(plan(at(17), needsWater: false)), isEmpty);
  });

  test('nothing is asked after midnight', () {
    final p = plan(at(1), undone: [habit('read')]);
    expect(now(p), isEmpty);
    expect(later(p).first, ('water', at(7)));
  });

  test('a fasting day has no food or water before iftar', () {
    final iftar = at(18, 10);
    final p = plan(at(13), iftar: iftar, undone: [habit('read')]);
    expect(now(p), ['read']);
    expect(later(p), [('water', iftar), ('iftar', iftar)]);
    expect(now(plan(at(19), iftar: iftar)), ['water', 'iftar']);
  });

  test('what was put off waits for its time, or for tomorrow', () {
    final p = plan(
      at(12),
      undone: [habit('read')],
      again: {'water': at(14), 'read': null},
    );
    expect(now(p), isEmpty);
    expect(later(p).first, ('lunch', at(13)));
    expect(later(p)[1], ('water', at(14)));
  });

  test('late is from ten until four', () {
    expect([21, 22, 23, 0, 3, 4].map((h) => isLate(at(h))), [
      false, true, true, true, true, false, //
    ]);
  });

  test('asks again on the half hour, and not late at night', () {
    expect(askAgainAt(at(12, 10)), at(14));
    expect(askAgainAt(at(12, 40)), at(14, 30));
    expect(askAgainAt(at(20, 59)), at(22, 30));
    expect(askAgainAt(at(21)), isNull);
    expect(askAgainAt(at(23)), isNull);
  });
}
