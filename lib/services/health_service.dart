import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/health_workout.dart';
import '../models/nutrition_entry.dart';
import '../models/step_entry.dart';
import '../models/user_profile.dart';
import '../models/weight_entry.dart';
import '../utils/dates.dart';
import 'database_service.dart';

const _healthEnabledKey = 'health_sync_enabled';

/// The last day everything was read, as a [dateKey]. Missing until the past
/// was brought in.
const _syncedKey = 'health_synced_until';

/// How much of the past comes in the first time.
const _pastDays = 365;

/// Read and saved together, so that a year does not have to fit in one go.
const _daysAtOnce = 30;

/// What Apple Health knows about a person. Null where it knows nothing, or
/// was not allowed to say.
typedef KnownAbout = ({Gender? gender, int? age, double? cm, double? kg});

typedef Night = ({double hours, int bed, int wake});

/// The nights in pieces of sleep, by the day they end on. One begins after 8 in
/// the evening or before noon, and what a watch and a band both saw counts
/// once.
Map<DateTime, Night> nightsOf(Iterable<({DateTime from, DateTime to})> asleep) {
  final pieces = <DateTime, List<({DateTime from, DateTime to})>>{};
  for (final piece in asleep) {
    final hour = piece.from.hour;
    if (!piece.to.isAfter(piece.from) || hour >= 12 && hour < 20) continue;
    (pieces[addDays(piece.from, hour >= 20 ? 1 : 0)] ??= []).add(piece);
  }
  return pieces.map((day, pieces) {
    pieces.sort((a, b) => a.from.compareTo(b.from));
    final bed = pieces.first.from;
    var wake = bed, slept = Duration.zero;
    for (final (:from, :to) in pieces) {
      if (!to.isAfter(wake)) continue;
      slept += to.difference(from.isAfter(wake) ? from : wake);
      wake = to;
    }
    return MapEntry(day, (
      hours: double.parse((slept.inMinutes / 60).toStringAsFixed(1)),
      bed: bed.difference(day).inMinutes,
      wake: wake.difference(day).inMinutes,
    ));
  });
}

class HealthService {
  /// Another one in tests.
  @visibleForTesting
  static HealthService instance = HealthService.only();
  factory HealthService() => instance;

  @visibleForTesting
  HealthService.only();

  final _uuid = const Uuid();
  final _db = DatabaseService();

  /// Devices that know the stages of sleep write those, and the others write
  /// that somebody was asleep.
  static const _asleep = [
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_LIGHT,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_REM,
  ];

  static const _read = [
    HealthDataType.DIETARY_ENERGY_CONSUMED,
    HealthDataType.DIETARY_PROTEIN_CONSUMED,
    HealthDataType.DIETARY_CARBS_CONSUMED,
    HealthDataType.DIETARY_FATS_CONSUMED,
    HealthDataType.WEIGHT,
    ..._asleep,
    HealthDataType.STEPS,
    HealthDataType.WORKOUT,
    HealthDataType.HEIGHT,
    HealthDataType.BIRTH_DATE,
    HealthDataType.GENDER,
  ];

  /// Health sync is only implemented for Apple HealthKit. Android (Health
  /// Connect) is not wired up, so it always reports disabled there.
  bool get isSupported => Platform.isIOS;

  Future<bool> get isEnabled async {
    if (!isSupported) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_healthEnabledKey) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_healthEnabledKey, value);
  }

  /// The phone asks only about what it was not asked about before.
  Future<bool> requestPermissions() async {
    if (!isSupported) return false;

    try {
      await Health().configure();
      return await Health().requestAuthorization(
        [..._read, HealthDataType.WATER],
        permissions: [
          for (final _ in _read) HealthDataAccess.READ,
          HealthDataAccess.READ_WRITE,
        ],
      );
    } catch (e) {
      return false;
    }
  }

  Future<void> _running = Future.value();

  /// Brings in what is new, and the last year the first time.
  Future<void> sync() => _running = _sync();

  /// Off, and nothing is being written any more.
  Future<void> stop() async {
    await setEnabled(false);
    await _running.catchError((Object _) {});
  }

  Future<void> _sync() async {
    if (!await isEnabled) return;
    await Health().configure();

    final prefs = await SharedPreferences.getInstance();
    final today = addDays(DateTime.now(), 0);
    final last = DateTime.tryParse(prefs.getString(_syncedKey) ?? '');
    // Who switched it on before there were workouts was not asked about them.
    if (last == null) await requestPermissions();
    // A band can write a day late, so the last week is always read again.
    final first = last == null
        ? addDays(today, -_pastDays)
        : addDays(last.isAfter(today) ? today : last, -6);

    var complete = true;
    for (var to = today; !to.isBefore(first); to = addDays(to, -_daysAtOnce)) {
      if (!await isEnabled) return;
      final from = addDays(to, 1 - _daysAtOnce);
      final done = await Future.wait([
        for (final part in [_nutrition, _weight, _sleep, _steps, _workouts])
          _try(() => part(from.isBefore(first) ? first : from, to)),
      ]);
      if (done.contains(false)) complete = false;
    }
    // Health is closed while the phone is locked. The same days come again.
    if (complete) await prefs.setString(_syncedKey, dateKey(today));
  }

  Future<bool> _try(Future<void> Function() part) async {
    try {
      await part();
      return true;
    } catch (e) {
      debugPrint('Health sync: $e');
      return false;
    }
  }

  /// What was written from the start of [from] to the end of [to].
  Future<List<HealthDataPoint>> _points(
    List<HealthDataType> types,
    DateTime from,
    DateTime to,
  ) => Health().getHealthDataFromTypes(
    startTime: from,
    endTime: addDays(to, 1),
    types: types,
  );

  double _number(HealthDataPoint point) =>
      (point.value as NumericHealthValue).numericValue.toDouble();

  Future<void> _nutrition(DateTime from, DateTime to) async {
    Future<Map<DateTime, double>> sums(HealthDataType type) async {
      final sums = <DateTime, double>{};
      for (final point in await _points([type], from, to)) {
        final day = addDays(point.dateFrom, 0);
        sums[day] = (sums[day] ?? 0) + _number(point);
      }
      return sums;
    }

    final calories = await sums(HealthDataType.DIETARY_ENERGY_CONSUMED);
    final protein = await sums(HealthDataType.DIETARY_PROTEIN_CONSUMED);
    final carbs = await sums(HealthDataType.DIETARY_CARBS_CONSUMED);
    final fat = await sums(HealthDataType.DIETARY_FATS_CONSUMED);
    for (final day in {
      for (final sums in [calories, protein, carbs, fat])
        for (final MapEntry(:key, :value) in sums.entries)
          if (value > 0) key,
    }) {
      await _db.upsertNutritionEntry(
        NutritionEntry(
          id: _uuid.v4(),
          weekId: (await _db.ensureWeek(day)).id,
          date: day,
          calories: calories[day] ?? 0,
          protein: protein[day] ?? 0,
          carbs: carbs[day] ?? 0,
          fat: fat[day] ?? 0,
        ),
        fromHealth: true,
      );
    }
  }

  Future<void> _weight(DateTime from, DateTime to) async {
    final points = await _points([HealthDataType.WEIGHT], from, to)
      ..sort((a, b) => a.dateFrom.compareTo(b.dateFrom));
    // The last one of a day stays.
    final days = {
      for (final point in points)
        if (_number(point) > 0) addDays(point.dateFrom, 0): _number(point),
    };
    for (final MapEntry(key: day, value: kg) in days.entries) {
      await _db.upsertWeightEntry(
        WeightEntry(
          id: _uuid.v4(),
          weekId: (await _db.ensureWeek(day)).id,
          date: day,
          weight: kg,
        ),
        fromHealth: true,
      );
    }
  }

  Future<void> _sleep(DateTime from, DateTime to) async {
    final points = await Health().getHealthDataFromTypes(
      // The night before the first day, and not the one that begins on the last.
      startTime: DateTime(from.year, from.month, from.day - 1, 20),
      endTime: DateTime(to.year, to.month, to.day, 12),
      types: _asleep,
    );
    final nights = nightsOf([
      for (final p in points) (from: p.dateFrom, to: p.dateTo),
    ]);
    for (final MapEntry(key: day, value: night) in nights.entries) {
      if (night.hours == 0) continue;
      await _db.updateSleep(day, night.hours, bed: night.bed, wake: night.wake);
    }
  }

  Future<void> _steps(DateTime from, DateTime to) async {
    final days = [for (var d = from; !d.isAfter(to); d = addDays(d, 1)) d];
    // The system total counts a step once even if both a phone and a watch
    // recorded it. Adding up raw samples counts it twice.
    final totals = await Future.wait([
      for (final day in days)
        Health().getTotalStepsInInterval(
          day,
          addDays(day, 1).subtract(const Duration(seconds: 1)),
        ),
    ]);
    final thisWeek = sundayOf(DateTime.now());
    for (final (i, day) in days.indexed) {
      final steps = totals[i] ?? 0;
      if (steps <= 0) continue;
      await _db.upsertStepEntry(
        StepEntry(
          id: _uuid.v4(),
          weekId: (await _db.ensureWeek(day)).id,
          date: day,
          steps: steps,
        ),
        // Steps don't say who wrote them, so the past that is there stays.
        replace: !day.isBefore(thisWeek),
      );
    }
  }

  Future<void> _workouts(DateTime from, DateTime to) async {
    final points = await _points([HealthDataType.WORKOUT], from, to);
    await _db.addHealthWorkouts([
      for (final p in points)
        HealthWorkout(
          id: p.uuid,
          kind: (p.value as WorkoutHealthValue).workoutActivityType.name
              .toLowerCase(),
          startedAt: p.dateFrom,
          endedAt: p.dateTo,
        ),
    ]);
  }

  /// Who the person is, for the first run.
  Future<KnownAbout> about() async {
    final now = DateTime.now();
    Future<double?> newest(HealthDataType type, int years) async {
      try {
        final points = await _points(
          [type],
          DateTime(now.year - years, now.month, now.day),
          now,
        );
        if (points.isEmpty) return null;
        return _number(
          points.reduce((a, b) => b.dateFrom.isAfter(a.dateFrom) ? b : a),
        );
      } catch (e) {
        debugPrint('Health: $e');
        return null;
      }
    }

    // Nothing at all outside of what the first run can ask for.
    double? between(double? value, double min, double max) =>
        value == null || value < min || value > max ? null : value;

    final born = await newest(HealthDataType.BIRTH_DATE, 1);
    final sex = await newest(HealthDataType.GENDER, 1);
    final metres = await newest(HealthDataType.HEIGHT, 20);
    return (
      // Apple's numbers: 1 is female, 2 is male, 0 is not said.
      gender: switch (sex) {
        1 => Gender.female,
        2 => Gender.male,
        _ => null,
      },
      // Zero is what comes when there is none.
      age: born == null || born == 0
          ? null
          : between(
              ageOn(
                now,
                DateTime.fromMillisecondsSinceEpoch((born * 1000).round()),
              ).toDouble(),
              10,
              100,
            )?.toInt(),
      cm: between(metres == null ? null : metres * 100, 100, 230),
      kg: between(await newest(HealthDataType.WEIGHT, 1), 20, 300),
    );
  }

  Future<bool> writeWaterIntake(int amountMl, DateTime time) async {
    if (!await isEnabled) return false;

    try {
      await Health().configure();
      return await Health().writeHealthData(
        value: amountMl / 1000.0, // convert ml to liters
        type: HealthDataType.WATER,
        unit: HealthDataUnit.LITER,
        startTime: time,
        endTime: time,
      );
    } catch (_) {
      return false;
    }
  }
}

/// Whole years from [born] to [day].
int ageOn(DateTime day, DateTime born) =>
    day.year -
    born.year -
    (day.month < born.month || day.month == born.month && day.day < born.day
        ? 1
        : 0);
