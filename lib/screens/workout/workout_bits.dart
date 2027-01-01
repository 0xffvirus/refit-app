import 'dart:math';
import 'package:flutter/material.dart';
import '../../figure/athlete.dart';
import '../../figure/figure.dart';
import '../../figure/lifts.dart';
import '../../figure/muscles.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../models/workout.dart';
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';

/// Keeps "100 × 6" in this order inside Arabic text, and on one line.
String _leftToRight(String text) =>
    '\u2066${text.replaceAll(' ', '\u00a0')}\u2069';

String kilos(double weight) => formatNumber(weight, decimals: 2);

/// `2:30`
String clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// What was done in a set: "100 × 6", "12 reps" or "0:45".
String setWords(AppLocalizations l, String exercise, double weight, int reps) =>
    exerciseOf(exercise).load == Load.time
    ? clock(reps)
    : weight > 0
    ? _leftToRight('${kilos(weight)} × $reps')
    : l.repCount(reps);

String wordsOf(AppLocalizations l, WorkoutSet set) =>
    setWords(l, set.exercise, set.weight, set.reps);

/// "4 × 6, 100 kg"
String planWords(AppLocalizations l, PlanItem item, double weight) {
  final held = exerciseOf(item.exercise).load == Load.time;
  return l.listed([
    _leftToRight('${item.sets} × ${held ? clock(item.reps) : item.reps}'),
    if (weight > 0 && !held) '${kilos(weight)} ${l.kg}',
  ]);
}

String nameOf(AppLocalizations l, String exercise) =>
    exerciseName(exercise, arabic: l.isArabic);

/// How hard [exercises] work each muscle together.
Map<Muscle, double> levelsOf(Iterable<String> exercises) {
  final levels = <Muscle, double>{};
  for (final key in exercises) {
    for (final MapEntry(key: m, :value) in musclesOf(key).entries) {
      levels[m] = max(levels[m] ?? 0, value);
    }
  }
  return levels;
}

/// The side of the body most of [levels] is on.
BodySide sideOf(Map<Muscle, double> levels) {
  double sum(Anatomy body) => levels.entries.fold(
    0,
    (sum, e) => sum + (body.muscles.containsKey(e.key) ? e.value : 0),
  );
  return sum(Anatomy.back) > sum(Anatomy.front)
      ? BodySide.back
      : BodySide.front;
}

/// The exercise as a small picture: the figure doing it, or where it is felt
/// for one that is not drawn.
class ExercisePicture extends StatelessWidget {
  final String exercise;
  final double size;

  const ExercisePicture(this.exercise, {super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    if (lifts[exercise] case final lift?) return LiftPicture(lift, size: size);
    final levels = musclesOf(exercise);
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: BodyMap(levels, side: sideOf(levels), height: size * 0.94),
      ),
    );
  }
}

/// The largest text of a screen.
TextStyle askStyle(AppLocalizations l, double size) => TextStyle(
  fontSize: l.isArabic ? size * 0.8 : size,
  height: l.isArabic ? 1.3 : 0.94,
  letterSpacing: l.isArabic ? 0 : size * -0.035,
  fontWeight: FontWeight.w800,
);

/// The name of a screen beside its buttons. Shrinks before it wraps.
class TopTitle extends StatelessWidget {
  final String text;

  const TopTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Expanded(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        header: true,
        child: Text(
          text,
          maxLines: 1,
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
      ),
    ),
  );
}

/// A row with a drawing, without a ground of its own.
class ExerciseRow extends StatelessWidget {
  final String exercise;
  final String note;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ExerciseRow(
    this.exercise, {
    super.key,
    required this.note,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 16, 6),
      child: Row(
        children: [
          ExercisePicture(exercise),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nameOf(AppLocalizations.of(context), exercise),
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  note,
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.3,
                    color: World.of(context).quiet,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    ),
  );
}

/// The buttons that stay at the bottom of a screen, above messages' place.
class Foot extends StatelessWidget {
  final World world;
  final List<Widget> children;

  /// Off when something behind it should show.
  final bool paint;

  const Foot(this.world, this.children, {super.key, this.paint = true});

  @override
  Widget build(BuildContext context) => InWorld(
    world,
    paint: paint,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        max(16, MediaQuery.viewPaddingOf(context).bottom),
      ),
      child: Row(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            child,
          ],
        ],
      ),
    ),
  );
}

// ── Plates ──

/// The discs for one side of a bar, heaviest first.
List<double> platesFor(double weight, double bar) {
  var left = (weight - bar) / 2;
  final plates = <double>[];
  for (final plate in const [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25]) {
    while (left >= plate - 0.001) {
      plates.add(plate);
      left -= plate;
    }
  }
  return plates;
}
