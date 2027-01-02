import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/user_profile.dart';
import 'package:habit_game/screens/onboarding/first_plan.dart';

void main() {
  About about({int age = 30, double kg = 70, int? aim, int? moves}) => About()
    ..gender = Gender.female
    ..age = age
    ..cm = 170
    ..kg = kg
    ..aim = aim
    ..moves = moves;

  test('goals follow the answers', () {
    expect(about().suggested('water'), 2300);
    expect(about(moves: 3).suggested('water'), 2450);
    // 1451.5 at rest, times 1.375.
    expect(about().suggested('food'), 2000);
    expect(about(aim: 0).suggested('food'), 1600);
    expect(about().suggested('gym'), isNull);
  });

  test('nothing is made up when something is missing', () {
    expect(About().suggested('water'), isNull);
    expect((about()..gender = null).suggested('food'), isNull);
    expect((about()..cm = null).suggested('food'), isNull);
  });

  test('no number for food under 18', () {
    expect(about(age: 17).food, isNull);
    expect(about(age: 18).food, isNotNull);
  });

  test('somebody light is not helped to lose', () {
    expect(about(kg: 50, aim: 0).food, about(kg: 50, aim: 1).food);
  });

  test('a goal stays on the wheel', () {
    for (final kg in [20.0, 300.0]) {
      for (final care in ['water', 'food']) {
        final goal = goals[care]!, value = about(kg: kg).suggested(care)!;
        expect(value, inInclusiveRange(goal.min, goal.max));
        expect(value % goal.step, 0);
      }
    }
  });
}
