import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/ai/action_registry.dart';
import 'package:habit_game/ai/actions.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final fixedNow = DateTime(2027, 1, 1, 12, 0); // a Friday
  late ActionRegistry registry;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    registry = ActionRegistry(
      buildActions(),
      ActionContext(sideEffects: false, clock: () => fixedNow),
    );
  });

  tearDown(() async {
    await DatabaseService.resetForTesting();
  });

  Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic> args = const {},
  ]) => registry.call(name, args);

  Future<void> expectError(
    String name,
    Map<String, dynamic> args,
    String code,
  ) async {
    try {
      await call(name, args);
      fail('expected ActionException($code)');
    } on ActionException catch (e) {
      expect(e.code, code);
    }
  }

  group('validation', () {
    test('unknown tool', () async {
      await expectError('nope', {}, 'NOT_FOUND');
    });

    test('missing required argument', () async {
      await expectError('add_habit', {}, 'VALIDATION_ERROR');
    });

    test('unknown argument rejected', () async {
      await expectError('add_habit', {'name': 'x', 'extra': 1}, 'VALIDATION_ERROR');
    });

    test('wrong type rejected', () async {
      await expectError('add_habit', {'name': 5}, 'VALIDATION_ERROR');
    });

    test('enum violation rejected', () async {
      await expectError('save_weekly_assessment', {
        'week_id': 'w',
        'sleep_committed': true,
        'calories_committed': true,
        'progress': 'amazing',
        'fatigue': 'low',
        'fluids_committed': true,
        'steps_committed': true,
      }, 'VALIDATION_ERROR');
    });

    test('range violation rejected', () async {
      await expectError('add_water', {'amount_ml': 99999}, 'VALIDATION_ERROR');
      await expectError('log_mood_sleep', {'mood': 9, 'sleep_hours': 8}, 'VALIDATION_ERROR');
    });

    test('bad date rejected', () async {
      await expectError('add_water', {'amount_ml': 250, 'date': 'jan 1'}, 'VALIDATION_ERROR');
    });
  });

  group('habits', () {
    test('add, list, complete, streak', () async {
      final added = await call('add_habit', {'name': 'Gym'});
      expect(added['name'], 'Gym');
      expect(added['streak'], 0);

      final list = await call('list_habits');
      final names = (list['habits'] as List).map((h) => h['name']);
      expect(names, contains('Gym'));

      final done = await call('set_habit_completion', {
        'habit': 'Gym',
        'completed': true,
      });
      expect(done['completed'], true);
      expect(done['streak'], 1);

      final overview = await call('get_today_overview');
      expect(overview['habits_completed'], 1);
      final gym = (overview['habits'] as List).firstWhere(
        (h) => h['name'] == 'Gym',
      );
      expect(gym['completed'], true);
    });

    test('set_habit_completion is idempotent and explicit', () async {
      await call('add_habit', {'name': 'Read'});
      await call('set_habit_completion', {'habit': 'Read', 'completed': true});
      await call('set_habit_completion', {'habit': 'Read', 'completed': true});
      var overview = await call('get_today_overview');
      expect(overview['habits_completed'], 1);

      await call('set_habit_completion', {'habit': 'Read', 'completed': false});
      overview = await call('get_today_overview');
      expect(overview['habits_completed'], 0);
    });

    test('completion for an explicit past date', () async {
      await call('add_habit', {'name': 'Run'});
      final r = await call('set_habit_completion', {
        'habit': 'Run',
        'completed': true,
        'date': '2026-12-31',
      });
      expect(r['date'], '2026-12-31');
      // App streak logic counts a streak ending yesterday as still alive.
      expect(r['streak'], 1);
    });

    test('rename by partial name', () async {
      await call('add_habit', {'name': 'Meditation'});
      final r = await call('rename_habit', {
        'habit': 'medit',
        'new_name': 'Deep meditation',
      });
      expect(r['name'], 'Deep meditation');
    });

    test('ambiguous name rejected', () async {
      await call('add_habit', {'name': 'Gym morning'});
      await call('add_habit', {'name': 'Gym evening'});
      await expectError('rename_habit', {
        'habit': 'gym',
        'new_name': 'x',
      }, 'AMBIGUOUS');
    });

    test('unknown habit rejected', () async {
      await expectError('delete_habit', {'habit': 'ghost'}, 'NOT_FOUND');
    });

    test('delete removes habit', () async {
      await call('add_habit', {'name': 'Temp'});
      await call('delete_habit', {'habit': 'Temp'});
      final list = await call('list_habits');
      final names = (list['habits'] as List).map((h) => h['name']);
      expect(names, isNot(contains('Temp')));
    });

    test('reorder requires every habit', () async {
      await call('add_habit', {'name': 'A'});
      await expectError('reorder_habits', {
        'ordered_habits': ['A'],
      }, 'VALIDATION_ERROR');
      final all = await call('list_habits');
      final names = [
        for (final h in (all['habits'] as List).reversed) h['name'] as String,
      ];
      final r = await call('reorder_habits', {'ordered_habits': names});
      expect((r['order'] as List).first, names.first);
    });
  });

  group('water', () {
    test('add water updates totals and goal state', () async {
      final r = await call('add_water', {'amount_ml': 500});
      expect(r['total_ml'], 500);
      expect(r['goal_ml'], 2500);
      expect(r['goal_reached'], false);

      await call('add_water', {'amount_ml': 2000});
      final overview = await call('get_today_overview');
      final water = overview['water'] as Map<String, dynamic>;
      expect(water['total_ml'], 2500);
      expect(water['goal_reached'], true);
      expect((water['entries'] as List).length, 2);
    });

    test('remove entry by id', () async {
      final added = await call('add_water', {'amount_ml': 300});
      final removed = await call('remove_water_entry', {
        'entry_id': added['entry_id'],
      });
      expect(removed['total_ml'], 0);
      await expectError('remove_water_entry', {
        'entry_id': added['entry_id'] as String,
      }, 'NOT_FOUND');
    });

    test('set goal', () async {
      final r = await call('set_water_goal', {'goal_ml': 3000});
      expect(r['goal_ml'], 3000);
      final overview = await call('get_today_overview');
      expect((overview['water'] as Map)['goal_ml'], 3000);
    });
  });

  group('fitness', () {
    test('log_nutrition auto-creates a Sunday-aligned week', () async {
      final r = await call('log_nutrition', {
        'calories': 2200,
        'protein': 150,
        'carbs': 200,
        'fat': 70,
      });
      expect(r['week_created'], true);
      // 2027-01-01 is a Friday; the containing week starts Sunday 2026-12-27.
      expect(r['date'], '2027-01-01');
      final weeks = await call('list_fitness_weeks');
      final week = (weeks['weeks'] as List).first;
      expect(week['start_date'], '2026-12-27');
      expect(week['end_date'], '2027-01-02');
    });

    test('second log reuses the same week', () async {
      await call('log_weight', {'weight_kg': 82.5});
      final r = await call('log_nutrition', {
        'calories': 2000,
        'protein': 140,
        'carbs': 180,
        'fat': 65,
      });
      expect(r['week_created'], false);
      final weeks = await call('list_fitness_weeks');
      expect((weeks['weeks'] as List).length, 1);
    });

    test('nutrition upsert replaces the same day', () async {
      await call('log_nutrition', {
        'calories': 2000,
        'protein': 100,
        'carbs': 200,
        'fat': 70,
      });
      await call('log_nutrition', {
        'calories': 2500,
        'protein': 160,
        'carbs': 220,
        'fat': 80,
      });
      final details = await call('get_week_details');
      final nutrition = details['nutrition'] as List;
      expect(nutrition.length, 1);
      expect(nutrition.first['calories'], 2500);
    });

    test('week details include weight and steps', () async {
      await call('log_weight', {'weight_kg': 82.5});
      await call('log_steps', {'steps': 8400});
      final details = await call('get_week_details');
      expect((details['weights'] as List).first['weight_kg'], 82.5);
      expect((details['steps'] as List).first['steps'], 8400);
    });

    test('get_week_details without any week errors', () async {
      await expectError('get_week_details', {}, 'NOT_FOUND');
    });

    test('create/delete week', () async {
      final created = await call('create_fitness_week', {
        'start_date': '2027-01-04',
      });
      expect(created['end_date'], '2027-01-10');
      // Same start date returns the existing week.
      final again = await call('create_fitness_week', {
        'start_date': '2027-01-04',
      });
      expect(again['week_id'], created['week_id']);

      await call('delete_fitness_week', {'week_id': created['week_id']});
      await expectError('delete_fitness_week', {
        'week_id': created['week_id'] as String,
      }, 'NOT_FOUND');
    });

    test('assessment and measurements round-trip', () async {
      final created = await call('create_fitness_week', {
        'start_date': '2026-12-28',
      });
      final weekId = created['week_id'] as String;
      await call('save_weekly_assessment', {
        'week_id': weekId,
        'sleep_committed': true,
        'calories_committed': false,
        'progress': 'normal',
        'fatigue': 'medium',
        'fluids_committed': true,
        'steps_committed': true,
      });
      await call('save_body_measurements', {
        'week_id': weekId,
        'chest': 100,
        'calves': 38,
        'waist': 85,
        'glutes': 102,
        'arm': 35,
        'thigh': 58,
      });
      final details = await call('get_week_details', {'week_id': weekId});
      expect((details['assessment'] as Map)['progress'], 'normal');
      expect((details['measurements'] as Map)['waist'], 85.0);
      // Photo paths stay internal.
      expect((details['measurements'] as Map).containsKey('front_photo_path'), false);
    });

    test('macro targets and step goal', () async {
      await call('set_macro_targets', {
        'calories': 2500,
        'protein': 180,
        'carbs': 250,
        'fat': 80,
      });
      final r = await call('log_nutrition', {
        'calories': 2000,
        'protein': 150,
        'carbs': 200,
        'fat': 70,
      });
      expect((r['targets'] as Map)['protein'], 180.0);

      final g = await call('set_step_goal', {'steps': 12000});
      expect(g['goal'], 12000);
    });
  });

  group('mood, profile, backup', () {
    test('mood/sleep upsert replaces the same day', () async {
      await call('log_mood_sleep', {'mood': 3, 'sleep_hours': 6.5});
      await call('log_mood_sleep', {'mood': 5, 'sleep_hours': 8});
      final overview = await call('get_today_overview');
      final ms = overview['mood_sleep'] as Map<String, dynamic>;
      expect(ms['mood'], 5);
      expect(ms['sleep_hours'], 8.0);
    });

    test('profile partial update', () async {
      await call('update_profile', {'name': 'Bahaa', 'age': 22});
      var p = await call('get_profile');
      expect(p['name'], 'Bahaa');
      expect(p['age'], 22);

      await call('update_profile', {'height_cm': 178});
      p = await call('get_profile');
      expect(p['name'], 'Bahaa');
      expect(p['height_cm'], 178.0);

      await expectError('update_profile', {'gender': 'other'}, 'VALIDATION_ERROR');
    });

    test('export_backup produces a valid backup document', () async {
      await call('add_habit', {'name': 'Gym'});
      final r = await call('export_backup');
      final backup = jsonDecode(r['json'] as String) as Map<String, dynamic>;
      expect(backup['version'], 6);
      expect((backup['habits'] as List).isNotEmpty, true);
    });
  });

  group('tool surface', () {
    test('every action exposes a valid MCP tool schema', () {
      final tools = registry.mcpTools();
      expect(tools.length, greaterThanOrEqualTo(20));
      for (final t in tools) {
        expect(t['name'], isA<String>());
        expect(t['description'], isA<String>());
        final schema = t['inputSchema'] as Map<String, dynamic>;
        expect(schema['type'], 'object');
        expect(schema['properties'], isA<Map>());
      }
      final names = tools.map((t) => t['name']).toList();
      expect(names.toSet().length, names.length);
    });
  });
}
