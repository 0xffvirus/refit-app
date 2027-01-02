import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _day = '2026-12-28';
const _made = '2026-12-28T09:00:00.000';

/// Something in every table that Refit 1.0.2 had.
const _rows = <String, Map<String, Object?>>{
  'habits': {'id': 'h', 'name': 'Read', 'sort_order': 0, 'created_at': _made},
  'habit_entries': {'id': 'he', 'habit_id': 'h', 'date': _day, 'completed': 1},
  'daily_logs': {'id': 'd', 'date': _day, 'mood': 4, 'sleep_hours': 7.5},
  'fitness_weeks': {
    'id': 'w',
    'start_date': '2026-12-27',
    'end_date': '2027-01-02',
    'created_at': _made,
  },
  'nutrition_entries': {
    'id': 'n',
    'week_id': 'w',
    'date': _day,
    'calories': 2100.0,
    'protein': 140.0,
    'carbs': 200.0,
    'fat': 70.0,
  },
  'weight_entries': {'id': 'we', 'week_id': 'w', 'date': _day, 'weight': 81.4},
  'weekly_assessments': {
    'id': 'a',
    'week_id': 'w',
    'sleep_committed': 1,
    'calories_committed': 1,
    'progress': 'no_progress',
    'fatigue': 'low',
    'fluids_committed': 0,
    'steps_committed': 1,
  },
  'body_measurements': {
    'id': 'b',
    'week_id': 'w',
    'chest': 101.0,
    'calves': 38.0,
    'waist': 84.0,
    'glutes': 99.0,
    'arm': 35.0,
    'thigh': 57.0,
    'front_photo_path': 'front.jpg',
    'back_photo_path': null,
  },
  'macro_targets': {
    'id': 1,
    'calories': 2200.0,
    'protein': 150.0,
    'carbs': 220.0,
    'fat': 70.0,
  },
  'water_goal': {'id': 1, 'daily_goal_ml': 3000},
  'water_entries': {
    'id': 'wa',
    'date': _day,
    'amount_ml': 500,
    'created_at': _made,
  },
  'step_entries': {'id': 's', 'week_id': 'w', 'date': _day, 'steps': 8123},
  'step_goal': {'id': 1, 'daily_goal': 9000},
  'user_profile': {
    'id': 1,
    'name': 'Sara',
    'gender': 'female',
    'age': 30,
    'height_cm': 165.0,
    'weight_kg': 62.0,
    'onboarding_seen': 1,
  },
};

void main() {
  test('everything in Refit 1.0.2 is still there in Dibs', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('refit');
    addTearDown(() async {
      await DatabaseService.resetForTesting();
      await dir.delete(recursive: true);
    });
    final path = p.join(dir.path, 'habit_game.db');
    final old = await openDatabase(
      path,
      version: 6,
      onCreate: (db, _) async {
        final sql = await File('test/services/refit_1_0_2.sql').readAsString();
        for (final one in sql.split(';')) {
          if (one.trim().isNotEmpty) await db.execute(one);
        }
      },
    );
    final tables = await old.query(
      'sqlite_master',
      where: "type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    expect({for (final t in tables) t['name']}, _rows.keys.toSet());
    for (final MapEntry(key: table, value: row) in _rows.entries) {
      await old.insert(table, row);
    }
    await old.close();

    await DatabaseService.resetForTesting(path: path);
    final db = await DatabaseService().database;
    for (final MapEntry(key: table, value: row) in _rows.entries) {
      final now = (await db.query(table)).single;
      expect({for (final k in row.keys) k: now[k]}, row, reason: table);
    }

    // An updated phone ends up with the same tables as a new one.
    Future<Map<String, Set<Object?>>> columns(Database db) async => {
      for (final t in await db.query(
        'sqlite_master',
        where: "type = 'table' AND name NOT LIKE 'sqlite_%'",
      ))
        t['name'] as String: {
          for (final c in await db.rawQuery('PRAGMA table_info(${t['name']})'))
            c['name'],
        },
    };
    final updated = await columns(db);
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    expect(updated, await columns(await DatabaseService().database));
  });
}
