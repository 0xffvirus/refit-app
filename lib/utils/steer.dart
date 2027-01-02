import 'dart:math';
import 'dates.dart';

/// What is needed before anything is said.
const foodDaysNeeded = 10, weightsNeeded = 4, _weightsOver = 10;

/// Looked at so far back.
const steerDays = 28;

/// What the last four weeks say. [advice] is null until there is enough, and
/// its `kcal` is what to eat a day from now on.
typedef Steer = ({
  int foodDays,
  int weights,
  ({int kcal, int ate, int burns, double perWeek})? advice,
});

/// A kilo of body weight is about this much food.
const _kiloKcal = 7700;

/// Works out what somebody uses a day from what they [eaten] and what their
/// [weight] did meanwhile, both by `YYYY-MM-DD`. What they forget to log is
/// forgotten on both sides, so the number still fits them.
///
/// [aim] is 0 to lose, 1 to stay and 2 to gain: half a percent of the weight a
/// week down, or a quarter up. It goes there in steps of 150 from [goal], and
/// never below 1,200.
Steer steer({
  required Map<String, double> eaten,
  required Map<String, double> weight,
  required DateTime today,
  required double goal,
  required int aim,
}) {
  final from = dateKey(addDays(today, -steerDays)), now = dateKey(today);
  Iterable<MapEntry<String, double>> recent(Map<String, double> days) =>
      days.entries.where((d) => d.key.compareTo(from) >= 0);

  // Today is still going, and a day with half of its meals says nothing.
  final all = [
    for (final d in recent(eaten))
      if (d.key != now && d.value > 0) d.value,
  ]..sort();
  final usual = goal > 0
      ? goal
      : all.isEmpty
      ? 0
      : all[all.length ~/ 2];
  final food = [
    for (final kcal in all)
      if (kcal >= usual / 2) kcal,
  ];

  final points = [
    for (final d in recent(weight))
      (
        DateTime.parse(d.key).difference(DateTime.parse(from)).inHours / 24,
        d.value,
      ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  // The last one counts once they are far enough apart.
  final wide =
      points.length > 1 && points.last.$1 - points.first.$1 >= _weightsOver - 1;
  final weights = wide ? points.length : min(points.length, weightsNeeded - 1);

  final none = (foodDays: food.length, weights: weights, advice: null);
  if (food.length < foodDaysNeeded || weights < weightsNeeded) return none;

  double mean(Iterable<double> v) => v.reduce((a, b) => a + b) / v.length;
  final x = mean(points.map((p) => p.$1)), y = mean(points.map((p) => p.$2));
  var up = 0.0, across = 0.0;
  for (final (day, kg) in points) {
    up += (day - x) * (kg - y);
    across += (day - x) * (day - x);
  }
  final perDay = up / across;
  final ate = mean(food);
  final burns = ate - perDay * _kiloKcal;
  // Nobody uses this little or this much: something was not logged right.
  if (burns < 1000 || burns > 6000) return none;

  final wanted = burns + y * const [-0.005, 0, 0.0025][aim] * _kiloKcal / 7;
  var kcal = goal > 0 ? goal + (wanted - goal).clamp(-150, 150) : wanted;
  // Less than this is only how weight goes up and down by itself.
  if (goal > 0 && (wanted - goal).abs() < 50) kcal = goal;
  return (
    foodDays: food.length,
    weights: weights,
    advice: (
      // A goal that is lower already is theirs, and it does not go down.
      kcal: max(
        goal >= 1200 || goal == 0 ? 1200 : goal.round(),
        (kcal / 10).round() * 10,
      ),
      ate: (ate / 10).round() * 10,
      burns: (burns / 10).round() * 10,
      perWeek: perDay * 7,
    ),
  );
}
