import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../models/body_measurement.dart';
import '../models/fitness_week.dart';
import '../models/health_workout.dart';
import '../models/step_entry.dart';
import '../models/weekly_assessment.dart';
import '../models/weight_entry.dart';
import '../services/database_service.dart';
import '../services/health_service.dart';
import '../services/photo_store.dart';
import '../utils/undo.dart';

class FitnessProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final HealthService _health = HealthService();
  final _uuid = const Uuid();

  Map<String, double> _macroTargets = {
    'calories': 0,
    'protein': 0,
    'carbs': 0,
    'fat': 0,
  };
  int _stepGoal = 10000;
  double? _weightGoal;
  WeightEntry? _latestWeight;
  int _todaySteps = 0;
  List<FitnessWeek> _weeks = [];
  List<BodyMeasurement> _bodies = [];
  List<HealthWorkout> _healthWorkouts = [];

  Map<String, double> get macroTargets => _macroTargets;
  int get stepGoal => _stepGoal;
  double? get weightGoal => _weightGoal;

  /// The last weight logged on any day.
  WeightEntry? get latestWeight => _latestWeight;
  int get todaySteps => _todaySteps;

  /// From a watch, a band or another app. Newest first.
  List<HealthWorkout> get healthWorkouts => _healthWorkouts;

  /// Measurements and photos, with the Sunday of their week. Oldest first.
  List<(DateTime, BodyMeasurement)> get bodies {
    final start = {for (final w in _weeks) w.id: w.startDate};
    return [for (final b in _bodies) (start[b.weekId]!, b)];
  }

  Future<void>? _healthSync;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Brings in what Apple Health has. Concurrent calls (app start and
  /// resume firing together) share a single in-flight sync.
  Future<void> syncHealthData() {
    return _healthSync ??= _syncHealthData().whenComplete(() {
      _healthSync = null;
    });
  }

  Future<void> _syncHealthData() async {
    await _health.sync();
    await loadHealthWorkouts();
    await initialize();
  }

  /// Apart from [initialize], because only Apple Health and a backup change
  /// them.
  Future<void> loadHealthWorkouts() async {
    _healthWorkouts = await _db.fetchHealthWorkouts();
    notifyListeners();
  }

  Future<void> initialize() async {
    final now = DateTime.now();
    _latestWeight = await _db.fetchLatestWeight();
    final steps = await _db.fetchDailyValues('step_entries', 'steps', now, now);
    _todaySteps = steps.values.firstOrNull?.round() ?? 0;
    _macroTargets = await _db.fetchMacroTargets();
    _stepGoal = await _db.fetchStepGoal();
    _weightGoal = await _db.fetchWeightGoal();
    final bodies = await _db.fetchAllMeasurements();
    _weeks = await _db.fetchAllFitnessWeeks();
    _bodies = bodies;
    notifyListeners();
  }

  Future<void> updateMacroTargets({
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
  }) async {
    await _db.updateMacroTargets(
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
    );
    _macroTargets = {
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
    notifyListeners();
  }

  Future<Undo> updateStepGoal(int goal) async {
    final was = _stepGoal;
    await _db.updateStepGoal(goal);
    _stepGoal = goal;
    notifyListeners();
    return () => updateStepGoal(was);
  }

  Future<Undo> setWeightGoal(double? goal) async {
    final was = _weightGoal;
    await _db.updateWeightGoal(goal);
    _weightGoal = goal;
    notifyListeners();
    return () => setWeightGoal(was);
  }

  // ── Days ──

  Future<Undo> logWeight(DateTime date, double weight) => _change(
    'weight_entries',
    date,
    (week) => _db.upsertWeightEntry(
      WeightEntry(id: _uuid.v4(), weekId: week, date: date, weight: weight),
    ),
  );

  Future<Undo> removeWeight(DateTime date) =>
      _change('weight_entries', date, null);

  Future<Undo> logSteps(DateTime date, int steps) => _change(
    'step_entries',
    date,
    (week) => _db.upsertStepEntry(
      StepEntry(id: _uuid.v4(), weekId: week, date: date, steps: steps),
    ),
  );

  /// Changes what [table] has for one day, or removes it without [save].
  Future<Undo> _change(
    String table,
    DateTime date,
    Future<void> Function(String weekId)? save,
  ) async {
    final was = await _db.fetchDayRow(table, date);
    if (save == null) {
      await _db.putDayRow(table, date, null);
    } else {
      await save((await _db.ensureWeek(date)).id);
    }
    await initialize();
    return () async {
      await _db.putDayRow(table, date, was);
      await initialize();
    };
  }

  // ── Weeks ──

  /// The measurements of the week of [date], empty when there are none yet.
  Future<BodyMeasurement> bodyOf(DateTime date) async {
    final week = await _db.ensureWeek(date);
    return await _db.fetchMeasurementForWeek(week.id) ??
        BodyMeasurement(
          id: _uuid.v4(),
          weekId: week.id,
          chest: 0,
          calves: 0,
          waist: 0,
          glutes: 0,
          arm: 0,
          thigh: 0,
        );
  }

  Future<void> saveBody(BodyMeasurement body) async {
    await _db.upsertBodyMeasurement(body);
    await initialize();
  }

  /// Deletes progress photos no week has any more. Only for when the app
  /// starts: nothing can be undone then.
  Future<void> tidyPhotos() async {
    final kept = {
      for (final b in await _db.fetchAllMeasurements())
        for (final stored in [b.frontPhotoPath, b.backPhotoPath])
          if (stored != null) p.basename(stored),
    };
    final directory = await PhotoStore.directory();
    for (final file in directory.listSync().whereType<File>()) {
      final name = p.basename(file.path);
      if (_photoName.hasMatch(name) && !kept.contains(name)) {
        await file.delete();
      }
    }
  }

  static final _photoName = RegExp(r'^(?!recipe_).*_(front|back)(_\d+)?\.jpg$');

  Future<WeeklyAssessment?> assessmentOf(DateTime date) async =>
      _db.fetchAssessmentForWeek((await _db.ensureWeek(date)).id);

  Future<void> saveAssessment(
    DateTime date, {
    required bool sleep,
    required bool calories,
    required bool fluids,
    required bool steps,
    required String progress,
    required String fatigue,
  }) async {
    final week = (await _db.ensureWeek(date)).id;
    await _db.upsertWeeklyAssessment(
      WeeklyAssessment(
        id: (await _db.fetchAssessmentForWeek(week))?.id ?? _uuid.v4(),
        weekId: week,
        sleepCommitted: sleep,
        caloriesCommitted: calories,
        fluidsCommitted: fluids,
        stepsCommitted: steps,
        progress: progress,
        fatigue: fatigue,
      ),
    );
  }
}
