import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/program.dart';
import '../models/workout.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../utils/dates.dart';
import '../utils/exercises.dart';
import '../utils/undo.dart';
import '../utils/units.dart';

/// The most weight a set suggests someone could lift once (Epley).
double oneRepMax(WorkoutSet set) =>
    set.reps == 1 ? set.weight : set.weight * (1 + set.reps / 30);

bool _beats(WorkoutSet a, WorkoutSet b) =>
    a.weight > 0 ? oneRepMax(a) > oneRepMax(b) : a.reps > b.reps;

/// A rest that is running, or stands still while the workout is paused.
typedef Rest = ({DateTime ends, Duration total});

class WorkoutProvider extends ChangeNotifier {
  WorkoutProvider({DateTime Function() clock = DateTime.now}) : _clock = clock;

  final DateTime Function() _clock;
  final DatabaseService _db = DatabaseService();
  final _uuid = const Uuid();
  bool _disposed = false;

  List<Workout> _workouts = [];
  List<WorkoutSet> _sets = [];
  Program? _program;
  List<Program> _others = [];
  bool loaded = false;

  /// The one in use. Null until someone makes one.
  Program? get program => _program;

  /// All of them, in the order they were added, so that none changes places
  /// when it is used.
  List<Program> get programs =>
      [?_program, ..._others]..sort((a, b) => a.id.compareTo(b.id));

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
    _program = await _db.fetchProgram();
    _others = await _db.fetchOtherPrograms();
    loaded = true;
    notifyListeners();
  }

  /// Keeps what was changed in [program], in use or not.
  Future<void> saveProgram(Program program) =>
      _others.any((p) => p.id == program.id)
      ? _putPrograms(_program, [
          for (final p in _others) p.id == program.id ? program : p,
        ])
      : _putPrograms(program, _others);

  /// Uses a new [program], and keeps the one there was.
  Future<Undo> addProgram(Program program) =>
      _change(program.copyWith(id: _uuid.v7()), [..._others, ?_program]);

  /// Changes to another of [programs].
  Future<Undo> useProgram(Program program) => _change(program, [
    for (final p in programs)
      if (p.id != program.id) p,
  ]);

  /// The next one is used when it was the one in use.
  Future<Undo> removeProgram(Program program) {
    final left = [
      for (final p in programs)
        if (p.id != program.id) p,
    ];
    final used = program.id == _program?.id ? left.firstOrNull : _program;
    return _change(used, [
      for (final p in left)
        if (p.id != used?.id) p,
    ]);
  }

  Future<Undo> _change(Program? program, List<Program> others) async {
    final (was, before) = (_program, _others);
    await _putPrograms(program, others);
    return () => _putPrograms(was, before);
  }

  Future<void> _putPrograms(Program? program, List<Program> others) async {
    _program = program;
    _others = others;
    notifyListeners();
    await _db.savePrograms(program, others);
  }

  /// Oldest first.
  List<WorkoutSet> setsOf(String workoutId) => [
    for (final s in _sets)
      if (s.workoutId == workoutId) s,
  ];

  /// Everything lifted, with both dumbbells counted.
  double volumeOf(String workoutId) => setsOf(workoutId).fold(
    0,
    (sum, s) =>
        sum +
        s.weight * s.reps * (exerciseOf(s.exercise).load == Load.bells ? 2 : 1),
  );

  /// What [workout] is made of: the plan, then anything else that was done.
  List<PlanItem> itemsOf(Workout workout) => [
    ...workout.items,
    for (final key in {for (final s in setsOf(workout.id)) s.exercise})
      if (!workout.items.any((i) => i.exercise == key)) PlanItem.of(key),
  ];

  int doneIn(Workout workout, String exercise) =>
      setsOf(workout.id).where((s) => s.exercise == exercise).length;

  /// Whole minutes since it started, without the time it was paused.
  int minutesOf(Workout workout) {
    final end =
        workout.finishedAt ?? (workout.id == active?.id ? _paused : null);
    final length = (end ?? _clock()).difference(workout.startedAt);
    return length.inMinutes < 1 ? 1 : length.inMinutes;
  }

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

  /// The numbers to offer for the next set: last time's for the same set,
  /// unless today already went another way. With [next] those of [nextLift].
  ({double weight, int reps}) offer(
    Workout workout,
    PlanItem item, {
    bool next = false,
  }) {
    final today = [
      for (final s in setsOf(workout.id))
        if (s.exercise == item.exercise) s,
    ];
    final last = previousSets(item.exercise, workout);
    final load = exerciseOf(item.exercise).load;
    if (last.isEmpty) {
      return (
        weight:
            today.lastOrNull?.weight ??
            (!load.hasWeight || _program?.kit == Kit.home && load.min == 0
                ? 0
                : massStored(load.first)),
        reps: item.reps,
      );
    }
    if (next) {
      final to = nextLift(item, last)!;
      final now = today.lastOrNull;
      return now == null || now.weight == to.weight
          ? to
          : (weight: now.weight, reps: now.reps);
    }
    WorkoutSet then(int i) => last[i.clamp(0, last.length - 1)];
    final i = today.length;
    final changed = i > 0 && today[i - 1].weight != then(i - 1).weight;
    return (
      weight: changed ? today[i - 1].weight : then(i).weight,
      reps: then(i).reps,
    );
  }

  /// The weight of the newest set of [exercise], or 0.
  double lastWeight(String exercise) =>
      _sets.where((s) => s.exercise == exercise).lastOrNull?.weight ?? 0;

  /// The newest finished workout of [date], if any.
  Workout? finishedOn(DateTime date) => _workouts
      .where((w) => w.finishedAt != null && isSameDay(w.date, date))
      .firstOrNull;

  /// The best of [exercise], with weight if it was ever done with any. Only
  /// those before [set] when it is given.
  WorkoutSet? bestOf(String exercise, {WorkoutSet? before}) {
    final sets = _sets
        .takeWhile((s) => s.id != before?.id)
        .where((s) => s.exercise == exercise);
    final weighted = before == null
        ? sets.any((s) => s.weight > 0)
        : before.weight > 0;
    return sets
        .where((s) => (s.weight > 0) == weighted)
        .fold<WorkoutSet?>(
          null,
          (best, s) => best == null || _beats(s, best) ? s : best,
        );
  }

  /// Whether [set] beat everything done before it. A first set is a starting
  /// point rather than a record.
  bool isRecord(WorkoutSet set) {
    final best = bestOf(set.exercise, before: set);
    return best != null && _beats(set, best);
  }

  /// Whether a set like this would be a record.
  bool wouldBeat(String exercise, double weight, int reps) => isRecord(
    WorkoutSet(
      id: '',
      workoutId: '',
      exercise: exercise,
      weight: weight,
      reps: reps,
      createdAt: _clock(),
    ),
  );

  /// The most of each of the last [count] workouts with [exercise]: kilograms,
  /// or repetitions when it was done without weight. Oldest first. [recent]
  /// leaves out what is over thirty days old, but for the last one there is.
  List<(DateTime, double)> history(
    String exercise, {
    int count = 8,
    bool recent = false,
  }) {
    final weighted = (bestOf(exercise)?.weight ?? 0) > 0;
    final most = <String, double>{};
    for (final s in _sets.where((s) => s.exercise == exercise)) {
      final value = weighted ? s.weight : s.reps.toDouble();
      if (value > (most[s.workoutId] ?? 0)) most[s.workoutId] = value;
    }
    final done = [
      for (final w
          in _workouts.where((w) => most.containsKey(w.id)).take(count))
        (w.date, most[w.id]!),
    ];
    return [
      for (final (i, h) in done.indexed)
        if (i == 0 || !recent || isRecent(h.$1)) h,
    ].reversed.toList();
  }

  /// Within the last thirty days, which everyone sees.
  bool isRecent(DateTime date) => !date.isBefore(addDays(_clock(), -30));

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

  /// Puts a deleted workout back with its [sets].
  Future<void> restore(Workout workout, List<WorkoutSet> sets) async {
    await _db.saveWorkout(workout);
    for (final set in sets) {
      await _db.saveWorkoutSet(set);
    }
    await load();
  }

  /// Carries on with the workout that is going, or starts one.
  Future<Workout> start({DayKind? day, List<PlanItem> items = const []}) async {
    if (active case final going?) return going;
    final now = _clock();
    final workout = Workout(
      id: _uuid.v4(),
      date: now,
      startedAt: now,
      day: day,
      items: items,
    );
    await _save(workout);
    return workout;
  }

  Future<void> _save(Workout workout) async {
    await _db.saveWorkout(workout);
    await load();
  }

  Future<void> setItems(Workout workout, List<PlanItem> items) =>
      _save(workout.copyWith(items: PlanItem.tidy(items)));

  /// Ends a workout. One without sets is thrown away, and one that was left
  /// open ended when its last set did.
  Future<void> finish(Workout workout) async {
    final last = setsOf(workout.id).lastOrNull?.createdAt;
    final end = _paused ?? _clock();
    _paused = null;
    setRest(0);
    if (last == null) return delete(workout.id);
    final forgotten = end.difference(last) > const Duration(minutes: 30);
    await _save(workout.copyWith(finishedAt: () => forgotten ? last : end));
  }

  /// Takes back [finish].
  Future<void> reopen(Workout workout) =>
      _save(workout.copyWith(finishedAt: () => null));

  // ── Rest and pause ──

  // shortcut: a rest and a pause are forgotten when the system closes the app.
  Rest? _rest;
  DateTime? _paused;

  Rest? get rest => _rest;
  bool get paused => _paused != null;

  Duration get restLeft {
    final left = _rest?.ends.difference(_paused ?? _clock()) ?? Duration.zero;
    return left.isNegative ? Duration.zero : left;
  }

  /// Tells someone who put the phone away. A paused rest has no end.
  void _remind() =>
      NotificationService.instance.restEnds(paused ? null : _rest?.ends);

  /// Starts a rest, or ends it with zero.
  void setRest(int seconds) {
    final total = Duration(seconds: seconds);
    _rest = seconds <= 0 ? null : (ends: _clock().add(total), total: total);
    _remind();
    notifyListeners();
  }

  void addRest(int seconds) {
    final was = _rest;
    if (was == null) return;
    final left = restLeft + Duration(seconds: seconds);
    if (left <= Duration.zero) return setRest(0);
    _rest = (
      ends: (_paused ?? _clock()).add(left),
      total: left > was.total ? left : was.total,
    );
    _remind();
    notifyListeners();
  }

  void pause() {
    _paused ??= _clock();
    _remind();
    notifyListeners();
  }

  /// The time it stood still does not count.
  Future<void> resume() async {
    final since = _paused;
    if (since == null) return;
    final gap = _clock().difference(since);
    _paused = null;
    if (_rest case final rest?) {
      _rest = (ends: rest.ends.add(gap), total: rest.total);
      _remind();
    }
    final going = active;
    if (going == null) return notifyListeners();
    await _save(going.copyWith(startedAt: going.startedAt.add(gap)));
  }

  Future<void> delete(String workoutId) async {
    if (workoutId == active?.id) {
      _paused = null;
      setRest(0);
    }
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
      // One added later belongs to the end of its workout.
      createdAt: workout.finishedAt ?? _clock(),
    );
    await saveSet(set);
    return set;
  }

  /// Puts [set] back, or changes the one with its id.
  Future<void> saveSet(WorkoutSet set) async {
    await _db.saveWorkoutSet(set);
    await load();
  }

  Future<void> removeSet(String id) async {
    await _db.deleteWorkoutSet(id);
    await load();
  }
}
