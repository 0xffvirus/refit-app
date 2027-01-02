import '../../models/user_profile.dart';
import '../../utils/calculations.dart';

/// What somebody can care about that has a goal with a number.
typedef Goal = ({
  double min,
  double max,
  double step,
  int every,

  /// To begin with, as long as nothing better is known.
  double easy,
});

const goals = <String, Goal>{
  'water': (min: 1000, max: 5000, step: 50, every: 10, easy: 2000),
  'food': (min: 1200, max: 4500, step: 10, every: 10, easy: 2200),
  'habits': (min: 5, max: 90, step: 5, every: 2, easy: 15),
  'gym': (min: 1, max: 7, step: 1, every: 1, easy: 3),
};

/// What was said about oneself. All of it may be left out.
class About {
  Gender? gender;
  int? age;
  double? cm, kg;

  /// 0 to 3, see [foodNeed].
  int? moves;

  /// 0 to lose, 1 to stay, 2 to gain.
  int? aim;

  /// The formula for food is one for adults, and nobody who is growing is
  /// asked about losing weight.
  bool get young => (age ?? 18) < 18;

  /// Null when it can't be worked out from this.
  double? get water {
    final kg = this.kg;
    if (kg == null) return null;
    final ml = waterNeed(kg, const [0, 1, 1, 2][moves ?? 1]);
    final (:min, :max, :step, every: _, easy: _) = goals['water']!;
    return ((ml / step).round() * step).clamp(min, max).toDouble();
  }

  FoodNeed? get food {
    final (gender, age, cm, kg) = (this.gender, this.age, this.cm, this.kg);
    if (gender == null || age == null || cm == null || kg == null || young) {
      return null;
    }
    // Nobody under the usual weights is helped to lose more.
    final light = bmi(kg, cm) < 18.5;
    return foodNeed(
      kg: kg,
      cm: cm,
      age: age.toDouble(),
      man: gender == Gender.male,
      activity: moves ?? 1,
      aim: light && aim == 0 ? 1 : aim ?? 1,
    );
  }

  double? suggested(String care) => switch (care) {
    'water' => water,
    'food' => switch (food?.kcal) {
      null => null,
      final kcal =>
        ((kcal / 10).round() * 10)
            .clamp(goals['food']!.min, goals['food']!.max)
            .toDouble(),
    },
    _ => null,
  };
}
