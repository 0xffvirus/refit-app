import 'dart:math';

/// Millilitres a day for someone of [kg]. [heat] is 0 for easy days, 1 for
/// normal and 2 for hot or active ones.
int waterNeed(double kg, int heat) => (kg * const [30, 33, 35][heat]).round();

typedef FoodNeed = ({int kcal, int protein, int carbs, int fat, bool least});

/// Mifflin-St Jeor, times how much someone moves (0 to 3), and a little under
/// or over it for an [aim] of 0 (lose), 1 (stay) or 2 (gain). Never below
/// 1,200, and [FoodNeed.least] says when that held it up.
FoodNeed foodNeed({
  required double kg,
  required double cm,
  required double age,
  required bool man,
  required int activity,
  required int aim,
}) {
  final rest = 10 * kg + 6.25 * cm - 5 * age + (man ? 5 : -161);
  final need =
      rest * const [1.2, 1.375, 1.55, 1.725][activity] +
      const [-400, 0, 300][aim];
  final kcal = max(need, 1200).round();
  final protein = (kg * 1.6).round(), fat = (kg * 0.85).round();
  return (
    kcal: kcal,
    protein: protein,
    carbs: max(0, ((kcal - protein * 4 - fat * 9) / 4).round()),
    fat: fat,
    least: need < 1200,
  );
}

/// The most someone could lift once: the mean of Epley, Brzycki and Lombardi.
double bestLift(double kg, int reps) => reps <= 1
    ? kg
    : (kg * (1 + reps / 30) + kg * 36 / (37 - reps) + kg * pow(reps, 0.1)) / 3;

/// The US Navy method, from a tape. Null when the waist is not wider than the
/// neck.
double? bodyFat({
  required bool man,
  required double waist,
  required double neck,
  required double hips,
  required double cm,
}) {
  if (waist <= neck) return null;
  double log10(double x) => log(x) / ln10;
  final density = man
      ? 1.0324 - 0.19077 * log10(waist - neck) + 0.15456 * log10(cm)
      : 1.29579 - 0.35004 * log10(waist + hips - neck) + 0.22100 * log10(cm);
  return (495 / density - 450).clamp(2, 60).toDouble();
}

double bmi(double kg, double cm) => kg / pow(cm / 100, 2);

/// The weights the WHO calls usual for an adult of this height.
(int, int) healthyRange(double cm) {
  final m2 = pow(cm / 100, 2);
  return ((18.5 * m2).round(), (24.9 * m2).round());
}
