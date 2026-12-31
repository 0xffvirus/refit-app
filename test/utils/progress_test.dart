import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:habit_game/utils/progress.dart';

void main() {
  final day = DateTime(2026, 11);
  Map<String, double> series(int n, double Function(int) value) => {
    for (var i = 0; i < n; i++) dateKey(addDays(day, i)): value(i),
  };

  test('averages only the days that were logged', () {
    final values = {'2026-11-01': 10.0, '2026-11-03': 20.0, '2026-11-09': 99.0};
    expect(averageBetween(values, day, addDays(day, 6)), 15);
    expect(averageBetween(values, addDays(day, 20), addDays(day, 26)), isNull);
  });

  test('says nothing about sleep without enough nights', () {
    expect(
      sleepAfterActiveDays(series(10, (_) => 5000), series(10, (_) => 7)),
      isNull,
    );
  });

  test('reports a clear difference and ignores noise', () {
    final steps = series(30, (i) => i.isEven ? 12000 : 3000);
    // Sleep belongs to the morning after the steps.
    final better = series(30, (i) => (i.isOdd ? 8 : 6.5) + i % 3 * .1);
    expect(sleepAfterActiveDays(steps, better), closeTo(1.5, 0.2));
    final random = series(30, (i) => 6 + (i * 7 % 5) * .5);
    expect(sleepAfterActiveDays(steps, random), 0);
  });
}
