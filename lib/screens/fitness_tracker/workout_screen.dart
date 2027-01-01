import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/workout.dart';
import '../../providers/workout_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/dishes.dart' show normalizeArabic;
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../widgets/ui.dart';

String setLabel(AppLocalizations l, WorkoutSet s) => s.weight == 0
    ? '${l.bodyweight} × ${s.reps}'
    : '${formatNumber(s.weight, decimals: 2)} ${l.kg} × ${s.reps}';

/// Carries on with the workout that is open, or starts one.
Future<void> openWorkout(BuildContext context) async {
  final workout = await context.read<WorkoutProvider>().start();
  if (context.mounted) open(context, WorkoutScreen(workoutId: workout.id));
}

/// Logs the sets of one workout.
class WorkoutScreen extends StatefulWidget {
  final String workoutId;

  const WorkoutScreen({super.key, required this.workoutId});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  // Picked but without a set yet, so not in the database.
  final _picked = <String>[];

  // shortcut: rests are 90 s and only run on this screen; add a setting and a
  // notification if people ask for them.
  static const _rest = Duration(seconds: 90);
  DateTime? _restEnds;
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _startRest() {
    _tick?.cancel();
    setState(() => _restEnds = DateTime.now().add(_rest));
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!DateTime.now().isBefore(_restEnds!)) {
        HapticFeedback.heavyImpact();
        _stopRest();
      } else {
        setState(() {});
      }
    });
  }

  void _stopRest() {
    _tick?.cancel();
    setState(() => _restEnds = null);
  }

  Future<void> _addSet(
    Workout workout,
    String exercise,
    double weight,
    int reps,
  ) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    final set = await provider.addSet(
      workout,
      exercise: exercise,
      weight: weight,
      reps: reps,
    );
    if (!mounted) return;
    if (provider.isRecord(set)) {
      HapticFeedback.mediumImpact();
      showMessage(context, '${l.newRecord}: ${setLabel(l, set)}');
    }
    if (workout.finishedAt == null) _startRest();
  }

  Future<void> _removeSet(WorkoutSet set) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    // Keep the exercise on screen when its only set goes.
    if (!_picked.contains(set.exercise)) _picked.add(set.exercise);
    await provider.removeSet(set.id);
    if (!mounted) return;
    showMessage(
      context,
      l.removed(setLabel(l, set)),
      onUndo: () => provider.restoreSet(set),
    );
  }

  Future<void> _pickExercise() async {
    final name = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ExercisePicker()),
    );
    if (name != null && mounted) {
      setState(() {
        if (!_picked.contains(name)) _picked.add(name);
      });
    }
  }

  Future<void> _finish(Workout workout) async {
    await context.read<WorkoutProvider>().finish(workout);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete(Workout workout) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    if (!await confirmDelete(
      context,
      title: l.deleteWorkout,
      body: l.deleteWorkoutConfirm,
    )) {
      return;
    }
    if (mounted) Navigator.pop(context);
    await provider.delete(workout.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final workout = provider.workouts
        .where((w) => w.id == widget.workoutId)
        .firstOrNull;
    if (workout == null) return const Scaffold();
    final sets = provider.setsOf(workout.id);
    final names = {for (final s in sets) s.exercise, ..._picked};
    final going = workout.finishedAt == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(going ? l.workout : l.longDate(workout.date)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 22),
            tooltip: l.deleteWorkout,
            onPressed: () => _delete(workout),
          ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: going
          ? SafeArea(
              minimum: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_restEnds != null) ...[
                    _restBar(l),
                    const SizedBox(height: 8),
                  ],
                  FilledButton(
                    onPressed: () => _finish(workout),
                    child: Text(l.finishWorkout),
                  ),
                ],
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          for (final name in names) ...[
            _ExercisePanel(
              key: ValueKey(name),
              exercise: name,
              sets: [
                for (final s in sets)
                  if (s.exercise == name) s,
              ],
              previous: provider.previousSets(name, workout),
              isRecord: provider.isRecord,
              onAdd: (weight, reps) => _addSet(workout, name, weight, reps),
              onRemove: _removeSet,
            ),
            const SizedBox(height: 12),
          ],
          SoftButton(l.addExercise, icon: Icons.add, onPressed: _pickExercise),
        ],
      ),
    );
  }

  Widget _restBar(AppLocalizations l) {
    final left = _restEnds!.difference(DateTime.now()).inSeconds + 1;
    return Row(
      children: [
        Expanded(
          child: Text(
            '${l.rest}  ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              fontFeatures: tabularFigures,
            ),
          ),
        ),
        TextButton(onPressed: _stopRest, child: Text(l.skipRest)),
      ],
    );
  }
}

class _ExercisePanel extends StatefulWidget {
  final String exercise;
  final List<WorkoutSet> sets;
  final List<WorkoutSet> previous;
  final bool Function(WorkoutSet) isRecord;
  final Future<void> Function(double weight, int reps) onAdd;
  final Future<void> Function(WorkoutSet) onRemove;

  const _ExercisePanel({
    super.key,
    required this.exercise,
    required this.sets,
    required this.previous,
    required this.isRecord,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  State<_ExercisePanel> createState() => _ExercisePanelState();
}

class _ExercisePanelState extends State<_ExercisePanel> {
  final _form = GlobalKey<FormState>();
  late final WorkoutSet? _last =
      widget.sets.lastOrNull ?? widget.previous.firstOrNull;
  late final _weight = TextEditingController(
    text: _last == null || _last.weight == 0
        ? ''
        : formatNumber(_last.weight, decimals: 2).replaceAll(',', ''),
  );
  late final _reps = TextEditingController(text: _last?.reps.toString() ?? '');

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  void _add() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    widget.onAdd(parseNumber(_weight.text) ?? 0, parseWholeNumber(_reps.text)!);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exerciseName(widget.exercise, arabic: l.isArabic),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (widget.previous.isNotEmpty)
                  Text(
                    l.lastTime(
                      widget.previous
                          .map((s) => setLabel(l, s))
                          .join(l.isArabic ? '، ' : ', '),
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          for (final (i, set) in widget.sets.indexed)
            Dismissible(
              key: ValueKey(set.id),
              direction: DismissDirection.endToStart,
              background: const DeleteBackground(),
              onDismissed: (_) => widget.onRemove(set),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(color: AppColors.textTertiary),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        setLabel(l, set),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ),
                    if (widget.isRecord(set))
                      Text(
                        l.newRecord,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.accent,
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      color: AppColors.textTertiary,
                      tooltip: '${l.delete} ${setLabel(l, set)}',
                      onPressed: () => widget.onRemove(set),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Form(
              key: _form,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [numberInputFormatter],
                      decoration: InputDecoration(labelText: l.weightKg),
                      validator: optionalNumberValidator(l),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _reps,
                      keyboardType: TextInputType.number,
                      inputFormatters: [numberInputFormatter],
                      decoration: InputDecoration(labelText: l.reps),
                      validator: positiveNumberValidator(l, whole: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _add,
                    tooltip: l.addSet,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceLight,
                      foregroundColor: AppColors.textPrimary,
                      minimumSize: const Size(56, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 22),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Returns an exercise key, or a name the user typed.
class ExercisePicker extends StatefulWidget {
  const ExercisePicker({super.key});

  @override
  State<ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<ExercisePicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recent = context.read<WorkoutProvider>().recentExercises;
    final q = normalizeArabic(_query);
    bool matches(String key) {
      final names = exercises[key];
      return normalizeArabic(
        names == null ? key : '${names.$1} ${names.$2}',
      ).contains(q);
    }

    final found = [
      for (final key in {...recent, ...exercises.keys})
        if (matches(key)) key,
    ];
    final exact = found.any(
      (key) => normalizeArabic(exerciseName(key, arabic: l.isArabic)) == q,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.addExercise)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: l.searchExercise,
                prefixIcon: const Icon(Icons.search, size: 20),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                Panel.rows(
                  children: [
                    if (_query.isNotEmpty && !exact)
                      ItemRow(
                        icon: Icons.add,
                        title: l.useName(_query),
                        trailing: const SizedBox.shrink(),
                        onTap: () => Navigator.pop(context, _query),
                      ),
                    for (final key in found)
                      ItemRow(
                        title: exerciseName(key, arabic: l.isArabic),
                        trailing: const SizedBox.shrink(),
                        onTap: () => Navigator.pop(context, key),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
