import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:habit_game/utils/steer.dart';

void main() {
  final today = DateTime(2027, 3, 28);
  Map<String, double> days(int n, double Function(int ago) value) => {
    for (var ago = n; ago >= 1; ago--)
      dateKey(addDays(today, -ago)): value(ago),
  };
  Steer run({
    required Map<String, double> eaten,
    required Map<String, double> weight,
    double goal = 2000,
    int aim = 1,
  }) => steer(eaten: eaten, weight: weight, today: today, goal: goal, aim: aim);

  test('nothing is said before there is enough', () {
    final food = days(9, (_) => 2000), kg = days(20, (_) => 80);
    expect(run(eaten: food, weight: kg).advice, isNull);
    expect(run(eaten: food, weight: kg).foodDays, 9);
    // Four weights within a few days are not enough either.
    final close = run(eaten: days(20, (_) => 2000), weight: days(5, (_) => 80));
    expect((close.weights, close.advice), (3, null));
  });

  test('works out what the body uses from what the weight did', () {
    // 2,000 a day and 0.05 kg less a day: 385 more were used than eaten.
    final said = run(
      eaten: days(27, (_) => 2000),
      weight: days(27, (ago) => 80 + ago * 0.05),
      aim: 1,
    ).advice!;
    expect(said.burns, 2390);
    expect(said.perWeek, closeTo(-0.35, 0.001));
    // To stay it goes up, but only a step at a time.
    expect(said.kcal, 2150);
  });

  test('goes down to lose and up to gain, and stays when it fits', () {
    final food = days(27, (_) => 2400), kg = days(27, (_) => 80.0);
    expect(run(eaten: food, weight: kg, goal: 2400, aim: 0).advice!.kcal, 2250);
    expect(run(eaten: food, weight: kg, goal: 2400, aim: 2).advice!.kcal, 2550);
    expect(run(eaten: food, weight: kg, goal: 2430).advice!.kcal, 2430);
    // Without a goal it is there at once.
    expect(run(eaten: food, weight: kg, goal: 0, aim: 0).advice!.kcal, 1960);
  });

  test('never goes below 1,200', () {
    final said = run(
      eaten: days(27, (_) => 1250),
      weight: days(27, (_) => 50),
      goal: 1250,
      aim: 0,
    ).advice!;
    expect(said.kcal, 1200);
  });

  test('leaves out today and days with half of their meals', () {
    final said = run(
      eaten: {
        ...days(27, (ago) => ago % 3 == 0 ? 500 : 2000),
        dateKey(today): 300,
      },
      weight: days(27, (_) => 80),
    );
    expect((said.foodDays, said.advice!.ate), (18, 2000));
  });

  test('says nothing about what cannot be right', () {
    final wild = run(
      eaten: days(27, (_) => 2000),
      weight: days(27, (ago) => 80 + ago * 0.6),
    );
    expect(wild.advice, isNull);
  });
}
