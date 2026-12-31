import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/habit.dart';
import '../models/habit_entry.dart';
import '../models/daily_log.dart';
import '../models/fitness_week.dart';
import '../models/nutrition_entry.dart';
import '../models/weight_entry.dart';
import '../models/weekly_assessment.dart';
import '../models/body_measurement.dart';
import '../models/water_entry.dart';
import '../models/step_entry.dart';
import '../models/user_profile.dart';
import 'backup_codec.dart';
import 'photo_store.dart';

const _databaseName = 'habit_game.db';
const _databaseVersion = 7;

// Layout of a backup zip.
const _backupJsonName = 'backup.json';
const _backupPhotosPrefix = 'photos/';

const _defaultHabits = ['Go to the gym', 'Read for 15 min'];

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

    // Seed default habits
    for (int i = 0; i < _defaultHabits.length; i++) {
      await db.insert('habits', {
        'id': const Uuid().v4(),
        'name': _defaultHabits[i],
        'sort_order': i,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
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

  Future<void> reorderHabits(List<Habit> habits) async {
    final db = await database;
    final batch = db.batch();
    for (int i = 0; i < habits.length; i++) {
      batch.update(
        'habits',
        {'sort_order': i},
        where: 'id = ?',
        whereArgs: [habits[i].id],
      );
    }
    await batch.commit(noResult: true);
  }

  // ── Habit Entries ──

  Future<List<HabitEntry>> fetchHabitEntriesForMonth(
    int year,
    int month,
  ) async {
    final db = await database;
    final startDate = '$year-${month.toString().padLeft(2, '0')}-01';
    final lastDay = DateTime(year, month + 1, 0).day;
    final endDate =
        '$year-${month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';

    final rows = await db.query(
      'habit_entries',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
    );
    return rows.map((r) => HabitEntry.fromMap(r)).toList();
  }

  Future<void> toggleHabitEntry({
    required String habitId,
    required DateTime date,
  }) async {
    final db = await database;
    final dateStr = _dateOnly(date);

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

  Future<List<DailyLog>> fetchDailyLogsForMonth(int year, int month) async {
    final db = await database;
    final startDate = '$year-${month.toString().padLeft(2, '0')}-01';
    final lastDay = DateTime(year, month + 1, 0).day;
    final endDate =
        '$year-${month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';

    final rows = await db.query(
      'daily_logs',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
    );
    return rows.map((r) => DailyLog.fromMap(r)).toList();
  }

  Future<void> upsertDailyLog(DailyLog log) async {
    final db = await database;
    await db.insert(
      'daily_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Saves sleep from the health app without touching the user's mood.
  Future<void> updateSleep(DateTime date, double sleepHours) async {
    final db = await database;
    await db.transaction((txn) async {
      final updated = await txn.update(
        'daily_logs',
        {'sleep_hours': sleepHours},
        where: 'date = ?',
        whereArgs: [_dateOnly(date)],
      );
      if (updated > 0) return;
      await txn.insert(
        'daily_logs',
        DailyLog(
          id: _uuid.v4(),
          date: date,
          mood: 3, // neutral until the user picks one
          sleepHours: sleepHours,
        ).toMap(),
      );
    });
  }

  // ── Fitness Weeks ──

  Future<List<FitnessWeek>> fetchAllFitnessWeeks() async {
    final db = await database;
    final rows = await db.query('fitness_weeks', orderBy: 'start_date DESC');
    return rows.map((r) => FitnessWeek.fromMap(r)).toList();
  }

  Future<FitnessWeek> createFitnessWeek(DateTime startDate) async {
    final db = await database;
    final startStr =
        '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';

    // Return existing week if one with the same start date exists
    final existing = await db.query(
      'fitness_weeks',
      where: 'start_date = ?',
      whereArgs: [startStr],
    );
    if (existing.isNotEmpty) {
      return FitnessWeek.fromMap(existing.first);
    }

    final endDate = startDate.add(const Duration(days: 6));
    final week = FitnessWeek(
      id: _uuid.v4(),
      startDate: startDate,
      endDate: endDate,
      createdAt: DateTime.now(),
    );
    await db.insert('fitness_weeks', week.toMap());
    return week;
  }

  Future<void> deleteFitnessWeek(String weekId) async {
    final db = await database;
    await db.delete('fitness_weeks', where: 'id = ?', whereArgs: [weekId]);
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

  // ── Weight Entries ──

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

  // ── Gamification helpers ──

  Future<int> fetchCurrentStreak(String habitId) async {
    final db = await database;
    final rows = await db.query(
      'habit_entries',
      where: 'habit_id = ? AND completed = 1',
      whereArgs: [habitId],
      orderBy: 'date DESC',
    );

    if (rows.isEmpty) return 0;

    int streak = 0;
    DateTime checkDate = DateTime.now();
    final dateStr = _dateOnly(checkDate);

    // Check if today is completed; if not, start from yesterday
    final todayEntry = rows.where((r) => r['date'] == dateStr).toList();
    if (todayEntry.isEmpty) {
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    final completedDates = rows.map((r) => r['date'] as String).toSet();

    while (completedDates.contains(_dateOnly(checkDate))) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    return streak;
  }

  String _dateOnly(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  // ── Step Entries ──

  Future<List<StepEntry>> fetchStepsForWeek(String weekId) async {
    final db = await database;
    final rows = await db.query(
      'step_entries',
      where: 'week_id = ?',
      whereArgs: [weekId],
      orderBy: 'date ASC',
    );
    return rows.map((r) => StepEntry.fromMap(r)).toList();
  }

  Future<void> upsertStepEntry(StepEntry entry) async {
    final db = await database;
    await db.insert(
      'step_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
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
    final dateStr = _dateOnly(date);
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
    await db.insert('water_entries', entry.toMap());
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

  /// Writes a zip with all data and the progress photos it refers to.
  Future<File> exportToFile() async {
    final jsonStr = await exportToJson();
    final photosDir = await PhotoStore.directory();
    final photos = {
      for (final m in await fetchAllMeasurements())
        for (final stored in [m.frontPhotoPath, m.backPhotoPath])
          if (stored != null) p.basename(stored),
    };
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(dir.path, 'habit_game_backup_$timestamp.zip'));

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
  Future<void> importFromFile(File file) async {
    if (!await _isZip(file)) {
      return importFromJson(await file.readAsString());
    }

    final input = InputFileStream(file.path);
    Directory? staging;
    try {
      final archive = ZipDecoder().decodeStream(input);
      final json = archive.findFile(_backupJsonName);
      if (json == null) {
        throw const BackupFormatException('Not a Refit backup');
      }
      final backup = parseBackup(
        utf8.decode(json.content),
        currentVersion: _databaseVersion,
      );

      // Unpack next to the current photos and only swap them in once the data
      // is restored, so a bad file leaves everything as it was.
      staging = await (await getTemporaryDirectory()).createTemp('restore');
      for (final row in backup.tables['body_measurements']!) {
        for (final column in ['front_photo_path', 'back_photo_path']) {
          final stored = row[column] as String?;
          if (stored == null) continue;
          final name = p.basename(stored);
          final photo = archive.findFile('$_backupPhotosPrefix$name');
          if (photo == null) continue;
          await PhotoStore.resolve(staging, name).writeAsBytes(photo.content);
        }
      }

      await _restore(backup);

      final photosDir = await PhotoStore.directory();
      for (final photo in staging.listSync().whereType<File>()) {
        await photo.copy(PhotoStore.resolve(photosDir, photo.path).path);
      }
    } finally {
      await input.close();
      await staging?.delete(recursive: true);
    }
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
