import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/workout.dart';
import '../services/database_service.dart';

/// The most weight a set suggests someone could lift once (Epley).
double oneRepMax(WorkoutSet set) =>
    set.reps == 1 ? set.weight : set.weight * (1 + set.reps / 30);

class WorkoutProvider extends ChangeNotifier {
  WorkoutProvider({DateTime Function() clock = DateTime.now}) : _clock = clock;

  final DateTime Function() _clock;
  final DatabaseService _db = DatabaseService();
  final _uuid = const Uuid();
  bool _disposed = false;

  List<Workout> _workouts = [];
  List<WorkoutSet> _sets = [];

  /// Newest first.
  List<Workout> get workouts => _workouts;

  /// The workout still going, if any.
  Workout? get active =>
      _workouts.where((w) => w.finishedAt == null).firstOrNull;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> load() async {
    _workouts = await _db.fetchWorkouts();
    _sets = await _db.fetchWorkoutSets();
    notifyListeners();
  }

  /// Oldest first.
  List<WorkoutSet> setsOf(String workoutId) => [
    for (final s in _sets)
      if (s.workoutId == workoutId) s,
  ];

  double volumeOf(String workoutId) =>
      setsOf(workoutId).fold(0, (sum, s) => sum + s.weight * s.reps);

  /// The sets of [exercise] the last time it was done before [workout].
  List<WorkoutSet> previousSets(String exercise, Workout workout) {
    final last = _sets
        .where(
          (s) =>
              s.exercise == exercise &&
              s.workoutId != workout.id &&
              s.createdAt.isBefore(workout.startedAt),
        )
        .lastOrNull;
    return last == null
        ? const []
        : setsOf(last.workoutId).where((s) => s.exercise == exercise).toList();
  }

  /// Whether [set] beat everything done before it. A first set is a starting
  /// point rather than a record.
  bool isRecord(WorkoutSet set) {
    final before = _sets
        .takeWhile((s) => s.id != set.id)
        .where((s) => s.exercise == set.exercise && s.weight > 0);
    return set.weight > 0 &&
        before.isNotEmpty &&
        before.every((s) => oneRepMax(s) < oneRepMax(set));
  }

  /// The best set of every exercise done with weight, strongest first.
  List<WorkoutSet> get records {
    final best = <String, WorkoutSet>{};
    for (final s in _sets.where((s) => s.weight > 0)) {
      final current = best[s.exercise];
      if (current == null || oneRepMax(s) > oneRepMax(current)) {
        best[s.exercise] = s;
      }
    }
    return best.values.toList()
      ..sort((a, b) => oneRepMax(b).compareTo(oneRepMax(a)));
  }

  /// Exercises done before, latest first.
  List<String> get recentExercises =>
      {for (final s in _sets.reversed) s.exercise}.toList();

  Future<Workout> start() async {
    if (active case final going?) return going;
    final now = _clock();
    final workout = Workout(id: _uuid.v4(), date: now, startedAt: now);
    await _db.saveWorkout(workout);
    await load();
    return workout;
  }

  /// Ends a workout. One without sets is thrown away.
  Future<void> finish(Workout workout) async {
    if (setsOf(workout.id).isEmpty) return delete(workout.id);
    await _db.saveWorkout(
      Workout(
        id: workout.id,
        date: workout.date,
        startedAt: workout.startedAt,
        finishedAt: _clock(),
      ),
    );
    await load();
  }

  Future<void> delete(String workoutId) async {
    await _db.deleteWorkout(workoutId);
    await load();
  }

  Future<WorkoutSet> addSet(
    Workout workout, {
    required String exercise,
    required double weight,
    required int reps,
  }) async {
    final set = WorkoutSet(
      id: _uuid.v4(),
      workoutId: workout.id,
      exercise: exercise,
      weight: weight,
      reps: reps,
      createdAt: _clock(),
    );
    await restoreSet(set);
    return set;
  }

  Future<void> restoreSet(WorkoutSet set) async {
    await _db.insertWorkoutSet(set);
    await load();
  }

  Future<void> removeSet(String id) async {
    await _db.deleteWorkoutSet(id);
    await load();
  }
}
