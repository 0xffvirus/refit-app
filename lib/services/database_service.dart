import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/recipe.dart';
import '../models/food_entry.dart';
import '../models/habit.dart';
import '../models/habit_entry.dart';
import '../models/daily_log.dart';
import '../models/fitness_week.dart';
import '../models/nutrition_entry.dart';
import '../models/weight_entry.dart';
import '../models/health_workout.dart';
import '../models/weekly_assessment.dart';
import '../models/body_measurement.dart';
import '../models/water_entry.dart';
import '../models/step_entry.dart';
import '../models/user_profile.dart';
import '../models/program.dart';
import '../models/workout.dart';
import '../utils/dates.dart';
import 'backup_codec.dart';
import 'photo_store.dart';

const _databaseName = 'habit_game.db';
const _databaseVersion = 14;

// Layout of a backup zip.
const _backupJsonName = 'backup.json';
const _backupPhotosPrefix = 'photos/';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;
  static String? _pathOverride;
  final _uuid = const Uuid();

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// Closes the open database and optionally points the service at a
  /// different path (e.g. `inMemoryDatabasePath`) for tests.
  @visibleForTesting
  static Future<void> resetForTesting({String? path}) async {
    await _database?.close();
    _database = null;
    _pathOverride = path;
  }

  Future<Database> _initDatabase() async {
    final path =
        _pathOverride ?? p.join(await getDatabasesPath(), _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  /// Takes the file off the phone. The next question makes an empty one.
  Future<void> deleteAll() async {
    final db = await database;
    final path = db.path;
    await db.close();
    _database = null;
    await deleteDatabase(path);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE habits (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        sort_order INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE habit_entries (
        id TEXT PRIMARY KEY,
        habit_id TEXT NOT NULL,
        date TEXT NOT NULL,
        completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (habit_id) REFERENCES habits (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_habit_entries_unique ON habit_entries (habit_id, date)
    ''');

    await db.execute('''
      CREATE TABLE daily_logs (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL UNIQUE,
        mood INTEGER NOT NULL,
        sleep_hours REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE fitness_weeks (
        id TEXT PRIMARY KEY,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE nutrition_entries (
        id TEXT PRIMARY KEY,
        week_id TEXT NOT NULL,
        date TEXT NOT NULL,
        calories REAL NOT NULL DEFAULT 0,
        protein REAL NOT NULL DEFAULT 0,
        carbs REAL NOT NULL DEFAULT 0,
        fat REAL NOT NULL DEFAULT 0,
        from_health INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_nutrition_unique ON nutrition_entries (week_id, date)
    ''');

    await db.execute('''
      CREATE TABLE weight_entries (
        id TEXT PRIMARY KEY,
        week_id TEXT NOT NULL,
        date TEXT NOT NULL,
        weight REAL NOT NULL,
        from_health INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_weight_unique ON weight_entries (week_id, date)
    ''');

    await db.execute('''
      CREATE TABLE weekly_assessments (
        id TEXT PRIMARY KEY,
        week_id TEXT NOT NULL UNIQUE,
        sleep_committed INTEGER NOT NULL DEFAULT 0,
        calories_committed INTEGER NOT NULL DEFAULT 0,
        progress TEXT NOT NULL DEFAULT 'no_progress',
        fatigue TEXT NOT NULL DEFAULT 'low',
        fluids_committed INTEGER NOT NULL DEFAULT 0,
        steps_committed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE body_measurements (
        id TEXT PRIMARY KEY,
        week_id TEXT NOT NULL UNIQUE,
        chest REAL NOT NULL DEFAULT 0,
        calves REAL NOT NULL DEFAULT 0,
        waist REAL NOT NULL DEFAULT 0,
        glutes REAL NOT NULL DEFAULT 0,
        arm REAL NOT NULL DEFAULT 0,
        thigh REAL NOT NULL DEFAULT 0,
        front_photo_path TEXT,
        back_photo_path TEXT,
        FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE macro_targets (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        calories REAL NOT NULL DEFAULT 0,
        protein REAL NOT NULL DEFAULT 0,
        carbs REAL NOT NULL DEFAULT 0,
        fat REAL NOT NULL DEFAULT 0
      )
    ''');

    await db.insert('macro_targets', {
      'id': 1,
      'calories': 0,
      'protein': 0,
      'carbs': 0,
      'fat': 0,
    });

    await db.execute('''
      CREATE TABLE water_goal (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        daily_goal_ml INTEGER NOT NULL DEFAULT 2500
      )
    ''');

    await db.insert('water_goal', {'id': 1, 'daily_goal_ml': 2500});

    await db.execute('''
      CREATE TABLE water_entries (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        amount_ml INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_water_entries_date ON water_entries (date)
    ''');

    await db.execute('''
      CREATE TABLE step_entries (
        id TEXT PRIMARY KEY,
        week_id TEXT NOT NULL,
        date TEXT NOT NULL,
        steps INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_step_entries_unique ON step_entries (week_id, date)
    ''');

    await db.execute('''
      CREATE TABLE step_goal (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        daily_goal INTEGER NOT NULL DEFAULT 10000
      )
    ''');

    await db.insert('step_goal', {'id': 1, 'daily_goal': 10000});

    // ── user profile (singleton) ──
    await db.execute('''
      CREATE TABLE user_profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        name TEXT,
        gender TEXT,
        age INTEGER,
        height_cm REAL,
        weight_kg REAL,
        onboarding_seen INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.insert('user_profile', {'id': 1, 'onboarding_seen': 0});

    await _addVersion8(db);
    await _addVersion9(db);
    await _addVersion10(db);
    await _addVersion11(db);
    await _addVersion12(db);
    await _addVersion13(db);
    await _addVersion14(db);
  }

  /// Habit schedules, the food diary, workouts and fasting days.
  Future<void> _addVersion8(Database db) async {
    for (final column in [
      "icon TEXT NOT NULL DEFAULT ''",
      'color INTEGER NOT NULL DEFAULT 0',
      'weekdays INTEGER NOT NULL DEFAULT 127',
      'weekly_target INTEGER NOT NULL DEFAULT 0',
      'target INTEGER NOT NULL DEFAULT 1',
      "unit TEXT NOT NULL DEFAULT ''",
      'reminder_minutes INTEGER',
      'archived INTEGER NOT NULL DEFAULT 0',
    ]) {
      await db.execute('ALTER TABLE habits ADD COLUMN $column');
    }
    await db.execute(
      'ALTER TABLE habit_entries ADD COLUMN amount INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute('''
      CREATE TABLE food_entries (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        meal TEXT NOT NULL,
        name TEXT NOT NULL,
        calories REAL NOT NULL DEFAULT 0,
        protein REAL NOT NULL DEFAULT 0,
        carbs REAL NOT NULL DEFAULT 0,
        fat REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_food_entries_date ON food_entries (date)',
    );
    await db.execute('''
      CREATE TABLE workouts (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        started_at TEXT NOT NULL,
        finished_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE workout_sets (
        id TEXT PRIMARY KEY,
        workout_id TEXT NOT NULL,
        exercise TEXT NOT NULL,
        weight REAL NOT NULL DEFAULT 0,
        reps INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (workout_id) REFERENCES workouts (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_workout_sets_exercise ON workout_sets (exercise)',
    );
    await db.execute('''
      CREATE TABLE fasting_days (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL UNIQUE,
        status TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS macro_targets (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          calories REAL NOT NULL DEFAULT 0,
          protein REAL NOT NULL DEFAULT 0,
          carbs REAL NOT NULL DEFAULT 0,
          fat REAL NOT NULL DEFAULT 0
        )
      ''');
      await db.insert('macro_targets', {
        'id': 1,
        'calories': 0,
        'protein': 0,
        'carbs': 0,
        'fat': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS water_goal (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          daily_goal_ml INTEGER NOT NULL DEFAULT 2500
        )
      ''');
      await db.insert('water_goal', {
        'id': 1,
        'daily_goal_ml': 2500,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      await db.execute('''
        CREATE TABLE IF NOT EXISTS water_entries (
          id TEXT PRIMARY KEY,
          date TEXT NOT NULL,
          amount_ml INTEGER NOT NULL,
          created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_water_entries_date ON water_entries (date)
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS step_entries (
          id TEXT PRIMARY KEY,
          week_id TEXT NOT NULL,
          date TEXT NOT NULL,
          steps INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
        )
      ''');
      await db.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS idx_step_entries_unique ON step_entries (week_id, date)
      ''');
    }
    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS step_goal (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          daily_goal INTEGER NOT NULL DEFAULT 10000
        )
      ''');
      await db.insert('step_goal', {
        'id': 1,
        'daily_goal': 10000,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (oldVersion < 6) {
      await db.execute('''
        CREATE TABLE user_profile (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          name TEXT,
          gender TEXT,
          age INTEGER,
          height_cm REAL,
          weight_kg REAL,
          onboarding_seen INTEGER NOT NULL DEFAULT 0
        )
      ''');
      // Existing user upgrading — skip onboarding
      await db.insert('user_profile', {'id': 1, 'onboarding_seen': 1});
    }
    if (oldVersion < 7) {
      // Where older rows came from is unknown. The default of 0 treats them as
      // typed by hand, so health sync never overwrites them.
      for (final table in ['nutrition_entries', 'weight_entries']) {
        await db.execute(
          'ALTER TABLE $table ADD COLUMN from_health INTEGER NOT NULL DEFAULT 0',
        );
      }
    }
    if (oldVersion < 8) await _addVersion8(db);
    if (oldVersion < 9) await _addVersion9(db);
    if (oldVersion < 10) await _addVersion10(db);
    if (oldVersion < 11) await _addVersion11(db);
    if (oldVersion < 12) await _addVersion12(db);
    if (oldVersion < 13) await _addVersion13(db);
    if (oldVersion < 14) await _addVersion14(db);
  }

  /// The programs that are kept beside the one in use.
  Future<void> _addVersion14(Database db) => db.execute('''
    CREATE TABLE other_programs (
      id TEXT PRIMARY KEY,
      data TEXT NOT NULL
    )
  ''');

  /// Workouts from Apple Health.
  Future<void> _addVersion13(Database db) => db.execute('''
    CREATE TABLE health_workouts (
      id TEXT PRIMARY KEY,
      kind TEXT NOT NULL,
      started_at TEXT NOT NULL,
      ended_at TEXT NOT NULL
    )
  ''');

  /// When a night began and ended, how it was, and who wrote it down. Older
  /// rows count as typed by hand, so health sync never overwrites them.
  Future<void> _addVersion12(Database db) async {
    for (final column in [
      'bed INTEGER',
      'wake INTEGER',
      'sleep_quality INTEGER NOT NULL DEFAULT 0',
      'from_health INTEGER NOT NULL DEFAULT 0',
    ]) {
      await db.execute('ALTER TABLE daily_logs ADD COLUMN $column');
    }
  }

  /// The weight someone would like to reach.
  Future<void> _addVersion11(Database db) =>
      db.execute('ALTER TABLE user_profile ADD COLUMN weight_goal REAL');

  /// The training program, and what was planned for a workout.
  Future<void> _addVersion10(Database db) async {
    await db.execute('''
      CREATE TABLE program (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        data TEXT NOT NULL
      )
    ''');
    await db.execute('ALTER TABLE workouts ADD COLUMN day TEXT');
    await db.execute(
      "ALTER TABLE workouts ADD COLUMN items TEXT NOT NULL DEFAULT '[]'",
    );
  }

  /// Own recipes, and the ids of the app's recipes that were saved.
  Future<void> _addVersion9(Database db) async {
    await db.execute('''
      CREATE TABLE recipes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        portions INTEGER NOT NULL,
        minutes INTEGER NOT NULL DEFAULT 0,
        ingredients TEXT NOT NULL,
        steps TEXT NOT NULL,
        photos TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE TABLE saved_recipes (id TEXT PRIMARY KEY)');
  }

  /// Writes [values] to the `id = 1` row of a singleton table, recreating the
  /// row from [singletonDefaults] if it is missing so updates never silently
  /// affect zero rows.
  Future<void> _upsertSingleton(
    String table,
    Map<String, Object?> values,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      final updated = await txn.update(
        table,
        values,
        where: 'id = ?',
        whereArgs: [1],
      );
      if (updated == 0) {
        await txn.insert(table, {
          ...singletonDefaults[table]!,
          ...values,
          'id': 1,
        });
      }
    });
  }

  // ── Macro Targets ──

  Future<Map<String, double>> fetchMacroTargets() async {
    final db = await database;
    final rows = await db.query(
      'macro_targets',
      where: 'id = ?',
      whereArgs: [1],
    );
    if (rows.isEmpty) {
      return {'calories': 0, 'protein': 0, 'carbs': 0, 'fat': 0};
    }
    final row = rows.first;
    return {
      'calories': (row['calories'] as num).toDouble(),
      'protein': (row['protein'] as num).toDouble(),
      'carbs': (row['carbs'] as num).toDouble(),
      'fat': (row['fat'] as num).toDouble(),
    };
  }

  Future<void> updateMacroTargets({
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
  }) async {
    await _upsertSingleton('macro_targets', {
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    });
  }

  // ── Step Goal ──

  Future<int> fetchStepGoal() async {
    final db = await database;
    final rows = await db.query('step_goal', where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) return 10000;
    return (rows.first['daily_goal'] as int?) ?? 10000;
  }

  Future<void> updateStepGoal(int goal) async {
    await _upsertSingleton('step_goal', {'daily_goal': goal});
  }

  // ── User Profile ──

  Future<UserProfile> fetchUserProfile() async {
    final db = await database;
    final rows = await db.query(
      'user_profile',
      where: 'id = ?',
      whereArgs: [1],
    );
    if (rows.isEmpty) {
      return UserProfile();
    }
    return UserProfile.fromMap(rows.first);
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    await _upsertSingleton('user_profile', profile.toMap());
  }

  Future<double?> fetchWeightGoal() async {
    final db = await database;
    final rows = await db.query('user_profile', columns: ['weight_goal']);
    return (rows.firstOrNull?['weight_goal'] as num?)?.toDouble();
  }

  Future<void> updateWeightGoal(double? goal) =>
      _upsertSingleton('user_profile', {'weight_goal': goal});

  // ── Habits ──

  Future<List<Habit>> fetchAllHabits() async {
    final db = await database;
    final rows = await db.query('habits', orderBy: 'sort_order ASC');
    return rows.map((r) => Habit.fromMap(r)).toList();
  }

  Future<void> insertHabit(Habit habit) async {
    final db = await database;
    await db.insert('habits', habit.toMap());
  }

  Future<void> updateHabit(Habit habit) async {
    final db = await database;
    await db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<void> deleteHabit(String habitId) async {
    final db = await database;
    await db.delete('habits', where: 'id = ?', whereArgs: [habitId]);
  }

  // ── Habit Entries ──

  Future<List<HabitEntry>> fetchHabitEntries() async {
    final db = await database;
    final rows = await db.query('habit_entries');
    return rows.map((r) => HabitEntry.fromMap(r)).toList();
  }

  /// Saves progress on a habit that has a target, such as 20 pages.
  Future<void> setHabitAmount(Habit habit, DateTime date, int amount) async {
    final db = await database;
    await db.insert(
      'habit_entries',
      HabitEntry(
        id: _uuid.v4(),
        habitId: habit.id,
        date: date,
        completed: amount >= habit.target,
        amount: amount,
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> toggleHabitEntry({
    required String habitId,
    required DateTime date,
  }) async {
    final db = await database;
    final dateStr = dateKey(date);

    final existing = await db.query(
      'habit_entries',
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habitId, dateStr],
    );

    if (existing.isEmpty) {
      await db.insert('habit_entries', {
        'id': _uuid.v4(),
        'habit_id': habitId,
        'date': dateStr,
        'completed': 1,
      });
    } else {
      final current = (existing.first['completed'] as int) == 1;
      await db.update(
        'habit_entries',
        {'completed': current ? 0 : 1},
        where: 'habit_id = ? AND date = ?',
        whereArgs: [habitId, dateStr],
      );
    }
  }

  // ── Daily Logs ──

  Future<List<DailyLog>> fetchDailyLogs() async {
    final db = await database;
    final rows = await db.query('daily_logs', orderBy: 'date');
    return rows.map((r) => DailyLog.fromMap(r)).toList();
  }

  /// [byHand] is false when only the mood changes, so that a night from the
  /// health app can still be updated by it.
  Future<void> upsertDailyLog(DailyLog log, {bool byHand = true}) async {
    final db = await database;
    await db.transaction((txn) async {
      final there = byHand
          ? const <Map<String, Object?>>[]
          : await txn.query(
              'daily_logs',
              columns: ['from_health'],
              where: 'date = ?',
              whereArgs: [dateKey(log.date)],
            );
      await txn.insert('daily_logs', {
        ...log.toMap(),
        'from_health': there.firstOrNull?['from_health'] ?? 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Saves a night from the health app. Leaves the mood alone, and a night
  /// that was set by hand.
  Future<void> updateSleep(
    DateTime date,
    double sleepHours, {
    int? bed,
    int? wake,
  }) async {
    final db = await database;
    final night = {
      'sleep_hours': sleepHours,
      'bed': bed,
      'wake': wake,
      'from_health': 1,
    };
    await db.transaction((txn) async {
      final there = await txn.query(
        'daily_logs',
        where: 'date = ?',
        whereArgs: [dateKey(date)],
      );
      if (there.isEmpty) {
        await txn.insert('daily_logs', {
          ...DailyLog(id: _uuid.v4(), date: date).toMap(),
          ...night,
        });
        return;
      }
      await txn.update(
        'daily_logs',
        night,
        where: 'date = ? AND (from_health = 1 OR sleep_hours = 0)',
        whereArgs: [dateKey(date)],
      );
    });
  }

  // ── Fitness Weeks ──

  Future<List<FitnessWeek>> fetchAllFitnessWeeks() async {
    final db = await database;
    final rows = await db.query('fitness_weeks', orderBy: 'start_date DESC');
    return rows.map((r) => FitnessWeek.fromMap(r)).toList();
  }

  /// The week that [date] belongs to, created if it doesn't exist yet.
  Future<FitnessWeek> ensureWeek(DateTime date) async {
    final db = await database;
    return db.transaction((txn) => _ensureWeek(txn, date));
  }

  Future<FitnessWeek> _ensureWeek(Transaction txn, DateTime date) async {
    final key = dateKey(date);
    final existing = await txn.query(
      'fitness_weeks',
      where: 'start_date <= ? AND end_date >= ?',
      whereArgs: [key, key],
      orderBy: 'start_date',
      limit: 1,
    );
    if (existing.isNotEmpty) return FitnessWeek.fromMap(existing.first);

    final start = sundayOf(date);
    final week = FitnessWeek(
      id: _uuid.v4(),
      startDate: start,
      endDate: addDays(start, 6),
      createdAt: DateTime.now(),
    );
    await txn.insert('fitness_weeks', week.toMap());
    return week;
  }

  /// Writes one entry per week and date. An entry typed by hand is never
  /// replaced by one from the health app.
  Future<void> _upsertDayEntry(
    String table,
    Map<String, Object?> row,
    bool fromHealth,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      if (fromHealth) {
        final manual = await txn.query(
          table,
          where: 'week_id = ? AND date = ? AND from_health = 0',
          whereArgs: [row['week_id'], row['date']],
        );
        if (manual.isNotEmpty) return;
      }
      await txn.insert(table, {
        ...row,
        'from_health': fromHealth ? 1 : 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  // ── Nutrition Entries ──

  Future<List<NutritionEntry>> fetchNutritionForWeek(String weekId) async {
    final db = await database;
    final rows = await db.query(
      'nutrition_entries',
      where: 'week_id = ?',
      whereArgs: [weekId],
      orderBy: 'date ASC',
    );
    return rows.map((r) => NutritionEntry.fromMap(r)).toList();
  }

  Future<void> upsertNutritionEntry(
    NutritionEntry entry, {
    bool fromHealth = false,
  }) => _upsertDayEntry('nutrition_entries', entry.toMap(), fromHealth);

  // ── Food diary ──

  Future<List<FoodEntry>> fetchFood(DateTime date) async {
    final db = await database;
    final rows = await db.query(
      'food_entries',
      where: 'date = ?',
      whereArgs: [dateKey(date)],
      orderBy: 'created_at',
    );
    return rows.map(FoodEntry.fromMap).toList();
  }

  /// Adds foods and brings the day total in `nutrition_entries` up to date. A
  /// total saved without any foods is kept as an entry with no name.
  Future<void> addFood(List<FoodEntry> entries) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final date in {for (final e in entries) dateKey(e.date)}) {
        await _keepOldTotal(txn, date);
      }
      for (final e in entries) {
        await txn.insert(
          'food_entries',
          e.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final date in {for (final e in entries) dateKey(e.date)}) {
        await _updateFoodTotal(txn, date);
      }
    });
  }

  Future<void> updateFood(FoodEntry entry) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'food_entries',
        entry.toMap(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );
      await _updateFoodTotal(txn, dateKey(entry.date));
    });
  }

  Future<void> deleteFood(FoodEntry entry) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('food_entries', where: 'id = ?', whereArgs: [entry.id]);
      await _updateFoodTotal(txn, dateKey(entry.date));
    });
  }

  Future<void> _keepOldTotal(Transaction txn, String date) async {
    final foods = await txn.query(
      'food_entries',
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    if (foods.isNotEmpty) return;
    final totals = await txn.query(
      'nutrition_entries',
      where: 'date = ?',
      whereArgs: [date],
    );
    for (final t in totals) {
      final macros = [t['calories'], t['protein'], t['carbs'], t['fat']];
      if (macros.every((m) => m == 0)) continue;
      await txn.insert('food_entries', {
        'id': _uuid.v4(),
        'date': date,
        'meal': 'snack',
        'name': '',
        'calories': t['calories'],
        'protein': t['protein'],
        'carbs': t['carbs'],
        'fat': t['fat'],
        'created_at': date,
      });
    }
  }

  Future<void> _updateFoodTotal(Transaction txn, String date) async {
    final sums = (await txn.rawQuery(
      'SELECT COUNT(*) AS n, SUM(calories) AS calories, '
      'SUM(protein) AS protein, SUM(carbs) AS carbs, SUM(fat) AS fat '
      'FROM food_entries WHERE date = ?',
      [date],
    )).first;
    await txn.delete('nutrition_entries', where: 'date = ?', whereArgs: [date]);
    if (sums['n'] == 0) return;
    final week = await _ensureWeek(txn, DateTime.parse(date));
    await txn.insert('nutrition_entries', {
      'id': _uuid.v4(),
      'week_id': week.id,
      'date': date,
      'calories': sums['calories'],
      'protein': sums['protein'],
      'carbs': sums['carbs'],
      'fat': sums['fat'],
    });
  }

  /// Foods eaten before, most often eaten first among the latest ones.
  Future<List<Recipe>> fetchRecipes() async {
    final db = await database;
    final rows = await db.query('recipes', orderBy: 'created_at DESC');
    return [for (final r in rows) Recipe.fromMap(r)];
  }

  Future<void> saveRecipe(Recipe recipe) async {
    final db = await database;
    await db.insert(
      'recipes',
      recipe.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRecipe(String id) async {
    final db = await database;
    await db.delete('recipes', where: 'id = ?', whereArgs: [id]);
  }

  Future<Set<String>> fetchSavedRecipes() async {
    final db = await database;
    return {for (final r in await db.query('saved_recipes')) r['id'] as String};
  }

  Future<void> setRecipeSaved(String id, bool saved) async {
    final db = await database;
    if (saved) {
      await db.insert('saved_recipes', {
        'id': id,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete('saved_recipes', where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<List<Food>> fetchKnownFoods({
    String query = '',
    String? meal,
    int limit = 30,
  }) async {
    final db = await database;
    final like = query.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');
    final rows = await db.rawQuery(
      // SQLite takes the other columns from the row that holds MAX().
      'SELECT name, calories, protein, carbs, fat, COUNT(*) AS n, '
      'MAX(created_at) AS last FROM food_entries '
      "WHERE name != '' AND name LIKE ? ESCAPE '\\' "
      '${meal == null ? '' : 'AND meal = ? '}'
      'GROUP BY name ORDER BY n DESC, last DESC LIMIT ?',
      ['%$like%', ?meal, limit],
    );
    return [
      for (final r in rows)
        Food(
          name: r['name'] as String,
          calories: (r['calories'] as num).toDouble(),
          protein: (r['protein'] as num).toDouble(),
          carbs: (r['carbs'] as num).toDouble(),
          fat: (r['fat'] as num).toDouble(),
        ),
    ];
  }

  // ── Workouts ──

  Future<void> saveWorkout(Workout workout) async {
    final db = await database;
    // Not a replace: that would delete the workout's sets.
    final updated = await db.update(
      'workouts',
      workout.toMap(),
      where: 'id = ?',
      whereArgs: [workout.id],
    );
    if (updated == 0) await db.insert('workouts', workout.toMap());
  }

  Future<void> deleteWorkout(String id) async {
    final db = await database;
    await db.delete('workouts', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Workout>> fetchWorkouts() async {
    final db = await database;
    final rows = await db.query('workouts', orderBy: 'started_at DESC');
    return rows.map(Workout.fromMap).toList();
  }

  Future<List<WorkoutSet>> fetchWorkoutSets() async {
    final db = await database;
    final rows = await db.query('workout_sets', orderBy: 'created_at');
    return rows.map(WorkoutSet.fromMap).toList();
  }

  Future<void> saveWorkoutSet(WorkoutSet set) async {
    final db = await database;
    await db.insert(
      'workout_sets',
      set.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteWorkoutSet(String id) async {
    final db = await database;
    await db.delete('workout_sets', where: 'id = ?', whereArgs: [id]);
  }

  /// Newest first.
  Future<List<HealthWorkout>> fetchHealthWorkouts() async {
    final db = await database;
    final rows = await db.query('health_workouts', orderBy: 'started_at DESC');
    return rows.map(HealthWorkout.fromMap).toList();
  }

  /// A workout that a watch and a band both wrote down is kept once.
  Future<void> addHealthWorkouts(List<HealthWorkout> workouts) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final row in workouts.map((w) => w.toMap())) {
        final there = await txn.query(
          'health_workouts',
          where: 'id = ? OR (started_at < ? AND ended_at > ?)',
          whereArgs: [row['id'], row['ended_at'], row['started_at']],
          limit: 1,
        );
        if (there.isEmpty) await txn.insert('health_workouts', row);
      }
    });
  }

  Future<Program?> fetchProgram() async {
    final db = await database;
    final rows = await db.query('program');
    return rows.isEmpty ? null : Program.fromMap(rows.first);
  }

  Future<List<Program>> fetchOtherPrograms() async {
    final db = await database;
    return [
      for (final row in await db.query('other_programs')) Program.fromMap(row),
    ];
  }

  /// The one in use and the [others], in place of all there were.
  Future<void> savePrograms(Program? program, List<Program> others) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('program');
      await txn.delete('other_programs');
      if (program != null) await txn.insert('program', program.toMap());
      for (final other in others) {
        await txn.insert('other_programs', {...other.toMap(), 'id': other.id});
      }
    });
  }

  // ── Fasting ──

  /// The days that are not as planned, by [dateKey]: `fasted`, `skipped`,
  /// `missed` for one to make up, or `made_up` when that is done.
  Future<Map<String, String>> fetchFastingDays() async {
    final db = await database;
    final rows = await db.query('fasting_days', orderBy: 'date');
    return {for (final r in rows) r['date'] as String: r['status'] as String};
  }

  Future<void> setFastingDay(String date, String? status) async {
    final db = await database;
    if (status == null) {
      await db.delete('fasting_days', where: 'date = ?', whereArgs: [date]);
      return;
    }
    await db.insert('fasting_days', {
      'id': _uuid.v4(),
      'date': date,
      'status': status,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ── Progress ──

  /// Every row of [table] between two days, oldest first.
  Future<Map<String, double>> fetchDailyValues(
    String table,
    String column,
    DateTime from,
    DateTime to,
  ) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT date, SUM($column) AS value FROM $table '
      'WHERE date >= ? AND date <= ? GROUP BY date ORDER BY date',
      [dateKey(from), dateKey(to)],
    );
    return {
      for (final r in rows) r['date'] as String: (r['value'] as num).toDouble(),
    };
  }

  // ── Weight Entries ──

  Future<WeightEntry?> fetchLatestWeight() async {
    final db = await database;
    final rows = await db.query(
      'weight_entries',
      orderBy: 'date DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : WeightEntry.fromMap(rows.first);
  }

  Future<List<WeightEntry>> fetchWeightsForWeek(String weekId) async {
    final db = await database;
    final rows = await db.query(
      'weight_entries',
      where: 'week_id = ?',
      whereArgs: [weekId],
      orderBy: 'date ASC',
    );
    return rows.map((r) => WeightEntry.fromMap(r)).toList();
  }

  Future<void> upsertWeightEntry(
    WeightEntry entry, {
    bool fromHealth = false,
  }) => _upsertDayEntry('weight_entries', entry.toMap(), fromHealth);

  /// What is stored for one day in `weight_entries` or `step_entries`, to put
  /// back with [putDayRow].
  Future<Map<String, Object?>?> fetchDayRow(String table, DateTime date) async {
    final db = await database;
    final rows = await db.query(
      table,
      where: 'date = ?',
      whereArgs: [dateKey(date)],
    );
    return rows.firstOrNull;
  }

  Future<void> putDayRow(
    String table,
    DateTime date,
    Map<String, Object?>? row,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(table, where: 'date = ?', whereArgs: [dateKey(date)]);
      if (row != null) await txn.insert(table, row);
    });
  }

  // ── Weekly Assessment ──

  Future<WeeklyAssessment?> fetchAssessmentForWeek(String weekId) async {
    final db = await database;
    final rows = await db.query(
      'weekly_assessments',
      where: 'week_id = ?',
      whereArgs: [weekId],
    );
    if (rows.isEmpty) return null;
    return WeeklyAssessment.fromMap(rows.first);
  }

  Future<void> upsertWeeklyAssessment(WeeklyAssessment assessment) async {
    final db = await database;
    await db.insert(
      'weekly_assessments',
      assessment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ── Body Measurements ──

  Future<BodyMeasurement?> fetchMeasurementForWeek(String weekId) async {
    final db = await database;
    final rows = await db.query(
      'body_measurements',
      where: 'week_id = ?',
      whereArgs: [weekId],
    );
    if (rows.isEmpty) return null;
    return BodyMeasurement.fromMap(rows.first);
  }

  Future<void> upsertBodyMeasurement(BodyMeasurement measurement) async {
    final db = await database;
    await db.insert(
      'body_measurements',
      measurement.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<BodyMeasurement>> fetchAllMeasurements() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT bm.* FROM body_measurements bm
      JOIN fitness_weeks fw ON bm.week_id = fw.id
      ORDER BY fw.start_date ASC
    ''');
    return rows.map((r) => BodyMeasurement.fromMap(r)).toList();
  }

  // ── Step Entries ──

  /// Without [replace], a day that has steps keeps them.
  Future<void> upsertStepEntry(StepEntry entry, {bool replace = true}) async {
    final db = await database;
    await db.insert(
      'step_entries',
      entry.toMap(),
      conflictAlgorithm: replace
          ? ConflictAlgorithm.replace
          : ConflictAlgorithm.ignore,
    );
  }

  // ── Water Tracking ──

  Future<int> fetchWaterGoal() async {
    final db = await database;
    final rows = await db.query('water_goal', where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) return 2500;
    return rows.first['daily_goal_ml'] as int;
  }

  Future<void> updateWaterGoal(int goalMl) async {
    await _upsertSingleton('water_goal', {'daily_goal_ml': goalMl});
  }

  Future<List<WaterEntry>> fetchWaterEntriesForDate(DateTime date) async {
    final db = await database;
    final dateStr = dateKey(date);
    final rows = await db.query(
      'water_entries',
      where: 'date = ?',
      whereArgs: [dateStr],
      orderBy: 'created_at DESC',
    );
    return rows.map((r) => WaterEntry.fromMap(r)).toList();
  }

  Future<void> insertWaterEntry(WaterEntry entry) async {
    final db = await database;
    await db.insert(
      'water_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteWaterEntry(String id) async {
    final db = await database;
    await db.delete('water_entries', where: 'id = ?', whereArgs: [id]);
  }

  // ── Backup & Restore ──

  Future<String> exportToJson() async {
    final db = await database;
    final Map<String, dynamic> backup = {
      'version': _databaseVersion,
      'exported_at': DateTime.now().toIso8601String(),
    };

    for (final table in backupTables) {
      final rows = await db.query(table);
      backup[table] = rows;
    }

    return jsonEncode(backup);
  }

  /// What is on this phone now, in the form of a backup.
  Future<ParsedBackup> contents() async =>
      parseBackup(await exportToJson(), currentVersion: _databaseVersion);

  /// Writes a zip with all data and the photos it refers to.
  Future<File> exportToFile() async {
    final jsonStr = await exportToJson();
    final photosDir = await PhotoStore.directory();
    final photos = {
      for (final m in await fetchAllMeasurements())
        for (final stored in [m.frontPhotoPath, m.backPhotoPath])
          if (stored != null) p.basename(stored),
      for (final r in await fetchRecipes())
        for (final stored in r.photos) p.basename(stored),
    };
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(dir.path, 'dibs_backup_$timestamp.zip'));

    final zip = ZipFileEncoder()..create(file.path);
    try {
      zip.addArchiveFile(ArchiveFile.string(_backupJsonName, jsonStr));
      for (final name in photos) {
        final photo = PhotoStore.resolve(photosDir, name);
        if (photo.existsSync()) {
          await zip.addFile(photo, '$_backupPhotosPrefix$name');
        }
      }
    } finally {
      await zip.close();
    }
    return file;
  }

  /// Replaces all data with the contents of a backup. The backup is fully
  /// validated first ([BackupFormatException] on failure) and restored in a
  /// single transaction, so a bad file leaves existing data untouched.
  Future<void> importFromJson(String jsonStr) async =>
      _restore(parseBackup(jsonStr, currentVersion: _databaseVersion));

  Future<void> _restore(ParsedBackup backup) async {
    final db = await database;

    await db.transaction((txn) async {
      // Clear all existing data in reverse dependency order
      for (final table in backupTables.reversed) {
        await txn.delete(table);
      }

      for (final table in backupTables) {
        final rows = backup.tables[table] ?? const [];
        final defaults = singletonDefaults[table];
        if (defaults != null) {
          // Older or partial backups may lack singleton rows; the app relies
          // on them existing, so always recreate the row over defaults.
          await txn.insert(table, {
            ...defaults,
            if (rows.isNotEmpty) ...rows.first,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
          continue;
        }
        for (final row in rows) {
          await txn.insert(table, row);
        }
      }

      // Prevent onboarding re-trigger after import
      await txn.update(
        'user_profile',
        {'onboarding_seen': 1},
        where: 'id = ?',
        whereArgs: [1],
      );
    });
  }

  /// Accepts a zip from [exportToFile], or the plain JSON older versions made.
  Future<void> importFromFile(File file) => _open(file, (
    backup,
    archive,
  ) async {
    if (archive == null) return _restore(backup);
    // Unpack next to the current photos and only swap them in once the
    // data is restored, so a bad file leaves everything as it was.
    final staging = await (await getTemporaryDirectory()).createTemp('restore');
    try {
      for (final name in backup.photos) {
        final photo = archive.findFile('$_backupPhotosPrefix$name');
        if (photo == null) continue;
        await PhotoStore.resolve(staging, name).writeAsBytes(photo.content);
      }
      await _restore(backup);
      final photosDir = await PhotoStore.directory();
      for (final photo in staging.listSync().whereType<File>()) {
        await photo.copy(PhotoStore.resolve(photosDir, photo.path).path);
      }
    } finally {
      await staging.delete(recursive: true);
    }
  });

  /// What a backup has in it, checked in the same way as when it is restored.
  Future<ParsedBackup> readBackup(File file) =>
      _open(file, (backup, _) async => backup);

  Future<T> _open<T>(
    File file,
    Future<T> Function(ParsedBackup backup, Archive? photos) use,
  ) async {
    if (!await _isZip(file)) {
      return use(
        parseBackup(
          await file.readAsString(),
          currentVersion: _databaseVersion,
        ),
        null,
      );
    }
    final input = InputFileStream(file.path);
    try {
      final archive = ZipDecoder().decodeStream(input);
      final json = archive.findFile(_backupJsonName);
      if (json == null) {
        throw const BackupFormatException('Not a Dibs backup');
      }
      return await use(
        parseBackup(
          utf8.decode(json.content),
          currentVersion: _databaseVersion,
        ),
        archive,
      );
    } finally {
      await input.close();
    }
  }

  /// What the phone had before the last restore. May not exist.
  Future<File> beforeRestore() async => File(
    p.join(
      (await getApplicationDocumentsDirectory()).path,
      'before_restore.zip',
    ),
  );

  /// Replaces everything with [file], which may be [beforeRestore] itself, and
  /// first keeps what is here now so that one can go back.
  Future<void> replaceWith(File file) async {
    final before = await beforeRestore();
    final made = await exportToFile();
    // Safe in its place before anything is replaced, under another name
    // because [file] may be the one from last time.
    final now = await made.copy('${before.path}.new');
    await made.delete();
    try {
      await importFromFile(file);
    } catch (_) {
      await now.delete();
      rethrow;
    }
    await now.rename(before.path);
  }

  Future<bool> _isZip(File file) async {
    final reader = await file.open();
    try {
      final head = await reader.read(2);
      return head.length == 2 && head[0] == 0x50 && head[1] == 0x4B; // "PK"
    } finally {
      await reader.close();
    }
  }
}
