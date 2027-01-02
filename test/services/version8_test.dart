import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/food_entry.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/models/nutrition_entry.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseService();
  final day = DateTime(2026, 9, 29, 13);

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
  });
  setUp(() => DatabaseService.resetForTesting(path: inMemoryDatabasePath));
  tearDown(() => DatabaseService.resetForTesting());

  test('upgrading from version 7 keeps habits and food', () async {
    final dir = await Directory.systemTemp.createTemp('refit_v7');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'old.db');
    final old = await openDatabase(
      path,
      version: 7,
      singleInstance: false,
      onCreate: (db, _) async {
        for (final sql in [
          'CREATE TABLE habits (id TEXT PRIMARY KEY, name TEXT NOT NULL, sort_order INTEGER NOT NULL, created_at TEXT NOT NULL)',
          'CREATE TABLE habit_entries (id TEXT PRIMARY KEY, habit_id TEXT NOT NULL, date TEXT NOT NULL, completed INTEGER NOT NULL DEFAULT 0)',
          'CREATE TABLE fitness_weeks (id TEXT PRIMARY KEY, start_date TEXT NOT NULL, end_date TEXT NOT NULL, created_at TEXT NOT NULL)',
          'CREATE TABLE nutrition_entries (id TEXT PRIMARY KEY, week_id TEXT NOT NULL, date TEXT NOT NULL, calories REAL NOT NULL DEFAULT 0, protein REAL NOT NULL DEFAULT 0, carbs REAL NOT NULL DEFAULT 0, fat REAL NOT NULL DEFAULT 0, from_health INTEGER NOT NULL DEFAULT 0)',
          'CREATE TABLE daily_logs (id TEXT PRIMARY KEY, date TEXT NOT NULL UNIQUE, mood INTEGER NOT NULL, sleep_hours REAL NOT NULL)',
          'CREATE TABLE user_profile (id INTEGER PRIMARY KEY CHECK (id = 1), name TEXT, gender TEXT, age INTEGER, height_cm REAL, weight_kg REAL, onboarding_seen INTEGER NOT NULL DEFAULT 0)',
          "INSERT INTO habits VALUES ('h', 'Read', 0, '2026-01-01T00:00:00.000')",
          "INSERT INTO habit_entries VALUES ('e', 'h', '2026-09-28', 1)",
          "INSERT INTO fitness_weeks VALUES ('w', '2026-09-27', '2026-10-03', '2026-09-27T00:00:00.000')",
          "INSERT INTO nutrition_entries VALUES ('n', 'w', '2026-09-29', 1500, 90, 160, 50, 0)",
        ]) {
          await db.execute(sql);
        }
      },
    );
    await old.close();

    await DatabaseService.resetForTesting(path: path);
    final habit = (await db.fetchAllHabits()).single;
    expect((habit.name, habit.weekdays, habit.target), ('Read', 127, 1));
    expect((await db.fetchHabitEntries()).single.completed, isTrue);
    expect(await db.fetchRecipes(), isEmpty);
    expect(await db.fetchProgram(), isNull);
    expect(await db.fetchWorkouts(), isEmpty);
    expect(await db.fetchWeightGoal(), isNull);
    await db.updateWeightGoal(78);
    expect(await db.fetchWeightGoal(), 78);
    await db.setRecipeSaved('kabsa', true);
    expect(await db.fetchSavedRecipes(), {'kabsa'});

    // The old day total stays, as an entry of its own.
    final diary = FoodProvider(clock: () => day);
    await diary.add(const Food(name: 'Laban', calories: 120), meal: 'snack');
    expect(diary.total.calories, 1620);
    expect(diary.entries.map((e) => e.name), unorderedEquals(['', 'Laban']));
    await DatabaseService.resetForTesting();
  });

  test('the diary keeps the week total in step', () async {
    final diary = FoodProvider(clock: () => day);
    await diary.add(
      const Food(name: 'Foul', calories: 300, protein: 15),
      meal: 'breakfast',
    );
    await diary.add(
      const Food(name: '50% off', calories: 200, protein: 5),
      meal: 'lunch',
    );
    final week = await db.ensureWeek(day);
    Future<List<NutritionEntry>> totals() => db.fetchNutritionForWeek(week.id);
    expect((await totals()).single.calories, 500);

    await diary.update(
      diary.entries.first,
      const Food(name: 'Foul', calories: 350),
    );
    expect((await totals()).single.calories, 550);

    // Health data can't replace a day that has a diary.
    await db.upsertNutritionEntry(
      NutritionEntry(
        id: 'x',
        weekId: week.id,
        date: day,
        calories: 9,
        protein: 0,
        carbs: 0,
        fat: 0,
      ),
      fromHealth: true,
    );
    expect((await totals()).single.calories, 550);

    // What people type is not a search pattern.
    expect((await db.fetchKnownFoods(query: '%')).single.name, '50% off');
    expect(await db.fetchKnownFoods(), hasLength(2));

    for (final e in [...diary.entries]) {
      await diary.remove(e);
    }
    expect(await totals(), isEmpty);
  });

  test('copying yesterday', () async {
    var now = day;
    final diary = FoodProvider(clock: () => now);
    await diary.add(const Food(name: 'Foul', calories: 300), meal: 'breakfast');
    now = DateTime(2026, 9, 30, 9);
    await diary.load();
    expect(diary.entries, isEmpty);
    expect(await diary.copyYesterday(), hasLength(1));
    expect(diary.entries.single.meal, 'breakfast');
  });

  test('habits with days off and with a target', () async {
    final provider = HabitProvider(clock: () => day); // a Tuesday
    await provider.saveHabit(
      Habit(
        id: 'pages',
        name: 'Read',
        sortOrder: 0,
        createdAt: day,
        target: 20,
        unit: 'pages',
      ),
    );
    await provider.saveHabit(
      Habit(
        id: 'fri',
        name: 'Long run',
        sortOrder: 1,
        createdAt: day,
        weekdays: 1 << 5,
      ),
    );
    expect(provider.habitsFor(day).map((h) => h.id), ['pages']);

    await provider.setAmount(provider.habits.first, day, 12);
    expect(provider.isHabitCompletedOnDate('pages', day), isFalse);
    expect(provider.amountOn('pages', day), 12);
    await provider.setAmount(provider.habits.first, day, 25);
    expect(provider.isHabitCompletedOnDate('pages', day), isTrue);
    expect(provider.streaks['pages'], 1);

    await provider.saveHabit(provider.habits.first.copyWith(archived: true));
    expect(provider.habits.map((h) => h.id), ['fri']);
    expect(provider.archivedHabits.single.id, 'pages');
  });

  test('logging a mood does not invent sleep', () async {
    final provider = HabitProvider(clock: () => day);
    await provider.saveDailyLog(date: day, mood: 4);
    expect(provider.getDailyLogForDate(day)!.sleepHours, 0);
    await provider.saveDailyLog(date: day, night: (-30, 420));
    expect(provider.getDailyLogForDate(day)!.mood, 4);
  });

  test('records compare sets of different lengths', () async {
    var now = day;
    final workouts = WorkoutProvider(clock: () => now);
    final first = await workouts.start();
    Future<bool> lift(double weight, int reps) async {
      now = now.add(const Duration(minutes: 3));
      final set = await workouts.addSet(
        workouts.active!,
        exercise: 'squat',
        weight: weight,
        reps: reps,
      );
      return workouts.isRecord(set);
    }

    expect(await lift(80, 5), isFalse); // nothing to beat yet
    expect(await lift(80, 4), isFalse);
    expect(await lift(75, 10), isTrue); // about 100 kg once, up from 93
    expect(workouts.records.single.weight, 75);
    await workouts.finish(first);
    expect(workouts.active, isNull);

    now = now.add(const Duration(days: 2));
    final second = await workouts.start();
    expect(workouts.previousSets('squat', second), hasLength(3));
    await workouts.finish(second); // empty, so not kept
    expect(workouts.workouts, hasLength(1));
  });
}
