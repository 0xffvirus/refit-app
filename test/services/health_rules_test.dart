import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/daily_log.dart';
import 'package:habit_game/models/health_workout.dart';
import 'package:habit_game/models/nutrition_entry.dart';
import 'package:habit_game/models/step_entry.dart';
import 'package:habit_game/models/weight_entry.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/health_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final db = DatabaseService();
  final day = DateTime(2026, 9, 28);

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() => DatabaseService.resetForTesting(path: inMemoryDatabasePath));
  tearDown(DatabaseService.resetForTesting);

  NutritionEntry food(String id, String weekId, double calories) =>
      NutritionEntry(
        id: id,
        weekId: weekId,
        date: day,
        calories: calories,
        protein: 0,
        carbs: 0,
        fat: 0,
      );
  WeightEntry weight(String id, String weekId, double kg) =>
      WeightEntry(id: id, weekId: weekId, date: day, weight: kg);

  test('syncing sleep keeps the mood and a night set by hand', () async {
    final other = DateTime(2026, 9, 29);
    Future<List<(int, double, int?)>> logs() async => [
      for (final l in await db.fetchDailyLogs()) (l.mood, l.sleepHours, l.bed),
    ];
    await db.upsertDailyLog(DailyLog(id: 'a', date: day, mood: 5));
    await db.updateSleep(day, 6.4, bed: -30, wake: 400);
    await db.updateSleep(other, 8);
    expect(await logs(), [(5, 6.4, -30), (0, 8.0, null)]);

    // The mood alone leaves the night to the health app.
    final night = (await db.fetchDailyLogs()).first;
    await db.upsertDailyLog(
      DailyLog(
        id: 'a',
        date: day,
        mood: 2,
        sleepHours: night.sleepHours,
        bed: night.bed,
        wake: night.wake,
      ),
      byHand: false,
    );
    await db.updateSleep(day, 6.5, bed: -40, wake: 400);
    expect((await logs()).first, (2, 6.5, -40));

    await db.upsertDailyLog(
      DailyLog(id: 'a', date: day, mood: 2, sleepHours: 7, bed: 0, wake: 420),
    );
    await db.updateSleep(day, 6.5, bed: -40, wake: 400);
    expect((await logs()).first, (2, 7.0, 0));
  });

  test('health data never replaces what was typed', () async {
    final week = (await db.ensureWeek(DateTime(2026, 9, 27))).id;
    await db.upsertNutritionEntry(food('m', week, 1800));
    await db.upsertNutritionEntry(food('h', week, 900), fromHealth: true);
    await db.upsertWeightEntry(weight('m', week, 81));
    await db.upsertWeightEntry(weight('h', week, 90), fromHealth: true);

    expect((await db.fetchNutritionForWeek(week)).single.calories, 1800);
    expect((await db.fetchWeightsForWeek(week)).single.weight, 81);
  });

  test('health data updates itself, and typing replaces it', () async {
    final week = (await db.ensureWeek(DateTime(2026, 9, 27))).id;
    await db.upsertWeightEntry(weight('h1', week, 80), fromHealth: true);
    await db.upsertWeightEntry(weight('h2', week, 80.5), fromHealth: true);
    expect((await db.fetchWeightsForWeek(week)).single.weight, 80.5);

    await db.upsertWeightEntry(weight('m', week, 81));
    expect((await db.fetchWeightsForWeek(week)).single.weight, 81);
  });

  test('a night in stages, from a watch and a band, counts once', () {
    DateTime at(int day, int hour, [int minute = 0]) =>
        DateTime(2026, 9, day, hour, minute);
    final nights = nightsOf([
      // A band with one long sleep, and a watch with its stages.
      (from: at(27, 23), to: at(28, 6)),
      (from: at(28, 2), to: at(28, 3)),
      (from: at(28, 5), to: at(28, 7)),
      // Awake from 7 to 7:30, and then a little more.
      (from: at(28, 7, 30), to: at(28, 8)),
      // A nap is not a night, and nothing is nothing.
      (from: at(28, 15), to: at(28, 16)),
      (from: at(29, 1), to: at(29, 1)),
      // After midnight belongs to the same morning.
      (from: at(30, 1), to: at(30, 6, 30)),
    ]);
    expect(nights, {
      at(28, 0): (hours: 8.5, bed: -60, wake: 480),
      at(30, 0): (hours: 5.5, bed: 60, wake: 390),
    });
  });

  test('a birthday later this year has not been yet', () {
    final born = DateTime(1990, 10, 5);
    expect(ageOn(DateTime(2026, 10, 4), born), 35);
    expect(ageOn(DateTime(2026, 10, 5), born), 36);
  });

  test('the past never changes steps that are there', () async {
    final week = (await db.ensureWeek(day)).id;
    Future<void> steps(int steps, {required bool replace}) =>
        db.upsertStepEntry(
          StepEntry(id: '$steps', weekId: week, date: day, steps: steps),
          replace: replace,
        );
    Future<double?> there() async => (await db.fetchDailyValues(
      'step_entries',
      'steps',
      day,
      day,
    )).values.firstOrNull;
    await steps(4000, replace: false);
    await steps(9000, replace: false);
    expect(await there(), 4000);
    await steps(9000, replace: true);
    expect(await there(), 9000);
  });

  test('a workout is kept once, and is in the backup', () async {
    HealthWorkout run(String id, int from, int to) => HealthWorkout(
      id: id,
      kind: 'running',
      startedAt: DateTime(2026, 9, 28, 18, from),
      endedAt: DateTime(2026, 9, 28, 18, to),
    );
    await db.addHealthWorkouts([run('band', 0, 40), run('watch', 2, 41)]);
    await db.addHealthWorkouts([run('band', 0, 40), run('next', 41, 55)]);
    Future<List<String>> ids() async => [
      for (final w in await db.fetchHealthWorkouts()) w.id,
    ];
    expect(await ids(), ['next', 'band']);
    // Not the workout of the day: there is nothing in it to carry on with.
    expect(await db.fetchWorkouts(), isEmpty);

    final backup = await db.exportToJson();
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    expect(await ids(), isEmpty);
    await db.importFromJson(backup);
    expect(await ids(), ['next', 'band']);
  });

  test('upgrading from version 6 keeps entries and protects them', () async {
    final dir = await Directory.systemTemp.createTemp('refit');
    addTearDown(() async {
      await DatabaseService.resetForTesting();
      await dir.delete(recursive: true);
    });
    final path = p.join(dir.path, 'v6.db');
    final old = await openDatabase(
      path,
      version: 6,
      onCreate: (d, _) async {
        await d.execute(
          'CREATE TABLE habits (id TEXT PRIMARY KEY, name TEXT NOT NULL, '
          'sort_order INTEGER NOT NULL, created_at TEXT NOT NULL)',
        );
        await d.execute(
          'CREATE TABLE habit_entries (id TEXT PRIMARY KEY, habit_id TEXT NOT '
          'NULL, date TEXT NOT NULL, completed INTEGER NOT NULL DEFAULT 0)',
        );
        await d.execute(
          'CREATE TABLE fitness_weeks (id TEXT PRIMARY KEY, start_date TEXT '
          'NOT NULL, end_date TEXT NOT NULL, created_at TEXT NOT NULL)',
        );
        await d.execute(
          'CREATE TABLE nutrition_entries (id TEXT PRIMARY KEY, week_id TEXT '
          'NOT NULL, date TEXT NOT NULL, calories REAL NOT NULL DEFAULT 0, '
          'protein REAL NOT NULL DEFAULT 0, carbs REAL NOT NULL DEFAULT 0, '
          'fat REAL NOT NULL DEFAULT 0)',
        );
        await d.execute(
          'CREATE TABLE weight_entries (id TEXT PRIMARY KEY, week_id TEXT NOT '
          'NULL, date TEXT NOT NULL, weight REAL NOT NULL)',
        );
        await d.execute(
          'CREATE TABLE daily_logs (id TEXT PRIMARY KEY, date TEXT NOT NULL '
          'UNIQUE, mood INTEGER NOT NULL, sleep_hours REAL NOT NULL)',
        );
        await d.execute(
          'CREATE TABLE user_profile (id INTEGER PRIMARY KEY CHECK (id = 1), '
          'name TEXT, gender TEXT, age INTEGER, height_cm REAL, weight_kg REAL, '
          'onboarding_seen INTEGER NOT NULL DEFAULT 0)',
        );
        await d.execute(
          'CREATE UNIQUE INDEX idx_weight_unique ON weight_entries (week_id, date)',
        );
      },
    );
    await old.insert('weight_entries', weight('old', 'w', 77).toMap());
    await old.close();

    await DatabaseService.resetForTesting(path: path);
    await db.upsertWeightEntry(weight('h', 'w', 90), fromHealth: true);
    expect((await db.fetchWeightsForWeek('w')).single.weight, 77);
    expect(await db.fetchNutritionForWeek('w'), isEmpty);
  });
}
