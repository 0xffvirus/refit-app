import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/utils/calculations.dart';

void main() {
  test('water follows the weight and the heat', () {
    expect(
      [
        for (final heat in [0, 1, 2]) waterNeed(80, heat),
      ],
      [2400, 2640, 2800],
    );
  });

  test('food is Mifflin-St Jeor, and its parts add up to it', () {
    // 10 × 82 + 6.25 × 178 − 5 × 29 + 5 = 1792.5, times 1.375.
    final need = foodNeed(
      kg: 82,
      cm: 178,
      age: 29,
      man: true,
      activity: 1,
      aim: 1,
    );
    expect(need.kcal, 2465);
    expect(
      need.protein * 4 + need.carbs * 4 + need.fat * 9,
      closeTo(need.kcal, 4),
    );
    expect(need.least, isFalse);
  });

  test('food never goes under 1,200, and says so', () {
    final need = foodNeed(
      kg: 42,
      cm: 150,
      age: 70,
      man: false,
      activity: 0,
      aim: 0,
    );
    expect((need.kcal, need.least), (1200, true));
    expect(need.carbs, isNonNegative);
  });

  test('a single lift is itself, and more of them point higher', () {
    expect(bestLift(100, 1), 100);
    expect(bestLift(60, 6), closeTo(71.1, 0.5));
    expect(bestLift(100, 10), greaterThan(bestLift(100, 5)));
  });

  test('body fat from a tape, and no answer for an impossible one', () {
    double? fat(bool man, double waist, double neck) =>
        bodyFat(man: man, waist: waist, neck: neck, hips: 98, cm: 178);
    expect(fat(true, 84, 38), closeTo(16, 1));
    expect(fat(false, 84, 38), closeTo(27, 1));
    expect(fat(true, 38, 38), isNull);
  });

  test('BMI and the usual weights agree with each other', () {
    final (from, to) = healthyRange(178);
    expect((from, to), (59, 79));
    expect(bmi(from.toDouble(), 178), closeTo(18.5, 0.3));
    expect(bmi(to.toDouble(), 178), closeTo(24.9, 0.3));
  });
}
