import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/workout.dart';
import '../../providers/workout_provider.dart';
import '../../utils/exercises.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'workout_bits.dart';

/// The sets of one exercise in a workout, to put right what was logged.
Future<void> showSets(
  BuildContext context,
  String workoutId,
  String exercise,
) => showSheet<void>(
  context,
  _Sets(workoutId, exercise),
  title: nameOf(AppLocalizations.of(context), exercise),
);

class _Sets extends StatelessWidget {
  final String workoutId, exercise;

  const _Sets(this.workoutId, this.exercise);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final workout = provider.workouts
        .where((w) => w.id == workoutId)
        .firstOrNull;
    final sets = [
      for (final s in provider.setsOf(workoutId))
        if (s.exercise == exercise) s,
    ];
    if (workout == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sets.isNotEmpty)
          Panel.rows(
            children: [
              for (final (i, set) in sets.indexed)
                _row(context, l, provider, i, set),
            ],
          ),
        const SizedBox(height: 10),
        BigButton(
          l.addSet,
          quiet: true,
          small: true,
          color: World.night.deeper,
          onPressed: () {
            final last = sets.lastOrNull;
            final item = provider
                .itemsOf(workout)
                .where((i) => i.exercise == exercise)
                .firstOrNull;
            if (last == null && item == null) return Navigator.pop(context);
            final offer = last == null ? provider.offer(workout, item!) : null;
            provider.addSet(
              workout,
              exercise: exercise,
              weight: last?.weight ?? offer!.weight,
              reps: last?.reps ?? offer!.reps,
            );
          },
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l,
    WorkoutProvider provider,
    int i,
    WorkoutSet set,
  ) {
    final load = exerciseOf(exercise).load;
    final held = load.timed;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.setNo(i + 1),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
          if (!held)
            _cell('${kilos(set.weight)} ${l.kg}', l.weight, () async {
              final weight = await askNumber(
                context,
                title: l.weight,
                unit: l.kg,
                initial: massShown(set.weight),
                allowZero: load.min == 0 || load == Load.self,
                max: usUnits ? 2200 : 1000,
              );
              if (weight != null) {
                await provider.saveSet(
                  set.copyWith(weight: massStored(weight)),
                );
              }
            }),
          const SizedBox(width: 4),
          _cell(
            held ? clock(set.reps) : l.repCount(set.reps),
            l.countOf(load),
            () async {
              final reps = await askNumber(
                context,
                title: l.countOf(load),
                unit: '',
                initial: max(1, set.reps ~/ load.unit),
                whole: true,
                max: 3600 / load.unit,
              );
              if (reps != null) {
                await provider.saveSet(
                  set.copyWith(reps: reps.round() * load.unit),
                );
              }
            },
          ),
          Pressable(
            label: '${l.delete}, ${l.setNo(i + 1)}',
            radius: 16,
            onTap: () async {
              await provider.removeSet(set.id);
              if (!context.mounted) return;
              showMessage(
                context,
                l.setRemoved,
                onUndo: () => provider.saveSet(set),
              );
            },
            child: const SizedBox.square(
              dimension: 48,
              child: Center(child: AppIcon('trash', size: 24)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(String text, String label, VoidCallback onTap) => Flexible(
    child: Pressable(
      label: '$label, $text',
      radius: 16,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: World.night.light,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          widthFactor: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    ),
  );
}
