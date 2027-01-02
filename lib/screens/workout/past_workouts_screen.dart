import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/workout_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../widgets/ui.dart';
import 'done_screen.dart';
import 'exercise_screen.dart';
import 'workout_bits.dart';

/// Every workout that was finished, and the best of each exercise.
class PastWorkoutsScreen extends StatelessWidget {
  const PastWorkoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final done = [
      for (final w in provider.workouts)
        if (w.finishedAt != null) w,
    ];
    final records = provider.records;
    final others = context.watch<FitnessProvider>().healthWorkouts;
    return Scaffold(
      appBar: AppBar(title: Text(l.pastWorkouts)),
      // shortcut: every row is built at once, use slivers when someone has
      // hundreds of workouts.
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          12,
          8,
          12,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (records.isNotEmpty) ...[
            SectionLabel(l.records),
            Panel.rows(
              children: [
                for (final set in records.take(8))
                  ExerciseRow(
                    set.exercise,
                    note: l.listed([
                      wordsOf(l, set),
                      if (set.reps > 1)
                        l.oneRepEstimate(
                          formatNumber(massShown(oneRepMax(set))),
                        ),
                    ]),
                    onTap: () => open(context, ExerciseScreen(set.exercise)),
                  ),
              ],
            ),
          ],
          SectionLabel(l.workouts),
          if (done.isEmpty)
            Panel(
              child: Text(
                l.noWorkouts,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            Panel.rows(
              children: [
                for (final w in done)
                  ItemRow(
                    title: l.listed([
                      if (w.day != null) l.workoutName(w.day),
                      l.shortDate(w.date),
                    ]),
                    subtitle: l.listed({
                      for (final s in provider.setsOf(w.id))
                        nameOf(l, s.exercise),
                    }),
                    trailing: Text(
                      l.setCount(provider.setsOf(w.id).length),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    onTap: () => open(context, DoneScreen(w.id)),
                  ),
              ],
            ),
          if (others.isNotEmpty) ...[
            SectionLabel(
              l.listed([
                '\u2068${l.appleHealth}\u2069',
                l.workoutCount(others.length),
              ]),
            ),
            Panel.rows(
              children: [
                // shortcut: only the last 50 are shown, add pages when someone
                // wants to look further back.
                for (final w in others.take(50))
                  ItemRow(
                    title: l.activity(w.kind),
                    subtitle: l.shortDate(w.startedAt),
                    trailing: Text(
                      l.minutes(w.minutes),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
