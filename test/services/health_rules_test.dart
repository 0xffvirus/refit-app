import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/daily_log.dart';
import 'package:habit_game/models/nutrition_entry.dart';
import 'package:habit_game/models/weight_entry.dart';
import 'package:habit_game/services/database_service.dart';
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
