import 'package:uuid/uuid.dart';

import '../models/body_measurement.dart';
import '../models/daily_log.dart';
import '../models/habit.dart';
import '../models/nutrition_entry.dart';
import '../models/step_entry.dart';
import '../models/user_profile.dart';
import '../models/water_entry.dart';
import '../models/weekly_assessment.dart';
import '../models/weight_entry.dart';
import '../services/health_service.dart';
import '../services/notification_service.dart';
import 'action_registry.dart';

const _uuid = Uuid();

/// Builds the full action surface. Both the embedded MCP server and the
/// in-app AI run these exact actions, so external agents and the built-in
/// assistant can never diverge in what they can do.
List<AppAction> buildActions() {
  return [
    // ── Reads ──
    AppAction(
      name: 'get_today_overview',
      description:
          'Everything about a day in one call: habits with completion and '
          'streaks, water total/goal with entry ids, mood & sleep log, and '
          'nutrition/weight/steps if a fitness week covers the date.',
      cardType: 'overview',
      inputSchema: _schema({
        'date': _dateProp('Day to inspect; defaults to today.'),
      }),
      run: _getTodayOverview,
    ),
    AppAction(
      name: 'list_habits',
      description: 'All habits in display order with current streaks.',
      cardType: 'habits',
      inputSchema: _schema(const {}),
      run: _listHabits,
    ),
    AppAction(
      name: 'list_fitness_weeks',
      description: 'All fitness weeks, newest first, with start/end dates.',
      cardType: 'weeks',
      inputSchema: _schema(const {}),
      run: _listFitnessWeeks,
    ),
    AppAction(
      name: 'get_week_details',
      description:
          'Nutrition, weight, steps, assessment and body measurements for a '
          'fitness week. Omit week_id for the week containing today.',
      cardType: 'week',
      inputSchema: _schema({
        'week_id': _strProp('Fitness week id.'),
      }),
      run: _getWeekDetails,
    ),
    AppAction(
      name: 'get_profile',
      description: 'The user profile: name, gender, age, height, weight.',
      cardType: 'profile',
      inputSchema: _schema(const {}),
      run: _getProfile,
    ),
    AppAction(
      name: 'export_backup',
      description:
          'Full data export as JSON — the same format the backup/restore '
          'feature produces. Large response.',
      cardType: 'generic',
      inputSchema: _schema(const {}),
      run: _exportBackup,
    ),

    // ── Habits ──
    AppAction(
      name: 'add_habit',
      description: 'Create a new habit.',
      cardType: 'habit',
      inputSchema: _schema(
        {'name': _strProp('Habit name, e.g. "Go to the gym".')},
        required: ['name'],
      ),
      run: _addHabit,
    ),
    AppAction(
      name: 'rename_habit',
      description: 'Rename an existing habit.',
      cardType: 'habit',
      inputSchema: _schema(
        {
          'habit': _strProp('Habit id or name (exact or partial).'),
          'new_name': _strProp('The new name.'),
        },
        required: ['habit', 'new_name'],
      ),
      run: _renameHabit,
    ),
    AppAction(
      name: 'delete_habit',
      description: 'Delete a habit and all of its entries.',
      cardType: 'generic',
      inputSchema: _schema(
        {'habit': _strProp('Habit id or name (exact or partial).')},
        required: ['habit'],
      ),
      run: _deleteHabit,
    ),
    AppAction(
      name: 'reorder_habits',
      description: 'Set the display order of all habits.',
      cardType: 'habits',
      inputSchema: _schema(
        {
          'ordered_habits': {
            'type': 'array',
            'items': {'type': 'string'},
            'description': 'Every habit id or name, in the desired order.',
          },
        },
        required: ['ordered_habits'],
      ),
      run: _reorderHabits,
    ),
    AppAction(
      name: 'set_habit_completion',
      description:
          'Mark a habit completed or not completed on a date. Explicit set, '
          'safe to retry — calling it twice with the same value changes '
          'nothing.',
      cardType: 'habit',
      inputSchema: _schema(
        {
          'habit': _strProp('Habit id or name (exact or partial).'),
          'completed': {
            'type': 'boolean',
            'description': 'true = done, false = not done.',
          },
          'date': _dateProp('Defaults to today.'),
        },
        required: ['habit', 'completed'],
      ),
      run: _setHabitCompletion,
    ),
    AppAction(
      name: 'log_mood_sleep',
      description: 'Save the daily mood (1-5) and sleep hours for a date.',
      cardType: 'mood',
      inputSchema: _schema(
        {
          'mood': {
            'type': 'integer',
            'minimum': 1,
            'maximum': 5,
            'description': 'Mood from 1 (bad) to 5 (great).',
          },
          'sleep_hours': {
            'type': 'number',
            'minimum': 0,
            'maximum': 24,
            'description': 'Hours slept.',
          },
          'date': _dateProp('Defaults to today.'),
        },
        required: ['mood', 'sleep_hours'],
      ),
      run: _logMoodSleep,
    ),

    // ── Fitness weeks ──
    AppAction(
      name: 'create_fitness_week',
      description:
          'Create a fitness week starting on a date (ends 6 days later). '
          'Returns the existing week if one already starts that day.',
      cardType: 'week',
      inputSchema: _schema(
        {'start_date': _dateProp('First day of the week.')},
        required: ['start_date'],
      ),
      run: _createFitnessWeek,
    ),
    AppAction(
      name: 'delete_fitness_week',
      description:
          'Delete a fitness week with all its nutrition, weight, steps, '
          'assessment and measurements.',
      cardType: 'generic',
      inputSchema: _schema(
        {'week_id': _strProp('Fitness week id.')},
        required: ['week_id'],
      ),
      run: _deleteFitnessWeek,
    ),

    // ── Nutrition / weight / steps ──
    AppAction(
      name: 'log_nutrition',
      description:
          'Set calories and macros for a day. Uses the fitness week '
          'containing the date, creating a Sunday-aligned week when none '
          'covers it.',
      cardType: 'nutrition',
      inputSchema: _schema(
        {
          'calories': _numProp('kcal.', minimum: 0),
          'protein': _numProp('grams.', minimum: 0),
          'carbs': _numProp('grams.', minimum: 0),
          'fat': _numProp('grams.', minimum: 0),
          'date': _dateProp('Defaults to today.'),
        },
        required: ['calories', 'protein', 'carbs', 'fat'],
      ),
      run: _logNutrition,
    ),
    AppAction(
      name: 'set_macro_targets',
      description: 'Set the daily macro targets used across all weeks.',
      cardType: 'nutrition',
      inputSchema: _schema(
        {
          'calories': _numProp('kcal target.', minimum: 0),
          'protein': _numProp('grams target.', minimum: 0),
          'carbs': _numProp('grams target.', minimum: 0),
          'fat': _numProp('grams target.', minimum: 0),
        },
        required: ['calories', 'protein', 'carbs', 'fat'],
      ),
      run: _setMacroTargets,
    ),
    AppAction(
      name: 'log_weight',
      description:
          'Record body weight (kg) for a day, in the week containing the '
          'date (created Sunday-aligned when missing).',
      cardType: 'weight',
      inputSchema: _schema(
        {
          'weight_kg': _numProp('Weight in kilograms.', minimum: 1),
          'date': _dateProp('Defaults to today.'),
        },
        required: ['weight_kg'],
      ),
      run: _logWeight,
    ),
    AppAction(
      name: 'log_steps',
      description:
          'Record the step count for a day, in the week containing the '
          'date (created Sunday-aligned when missing).',
      cardType: 'steps',
      inputSchema: _schema(
        {
          'steps': {
            'type': 'integer',
            'minimum': 0,
            'description': 'Total steps that day.',
          },
          'date': _dateProp('Defaults to today.'),
        },
        required: ['steps'],
      ),
      run: _logSteps,
    ),
    AppAction(
      name: 'set_step_goal',
      description: 'Set the daily step goal.',
      cardType: 'steps',
      inputSchema: _schema(
        {
          'steps': {
            'type': 'integer',
            'minimum': 1,
            'description': 'Daily step goal.',
          },
        },
        required: ['steps'],
      ),
      run: _setStepGoal,
    ),
    AppAction(
      name: 'save_weekly_assessment',
      description: 'Save or update the self-assessment of a fitness week.',
      cardType: 'week',
      inputSchema: _schema(
        {
          'week_id': _strProp('Fitness week id.'),
          'sleep_committed': {'type': 'boolean'},
          'calories_committed': {'type': 'boolean'},
          'progress': {
            'type': 'string',
            'enum': ['no_progress', 'slight', 'normal', 'historic'],
          },
          'fatigue': {
            'type': 'string',
            'enum': ['low', 'medium', 'high'],
          },
          'fluids_committed': {'type': 'boolean'},
          'steps_committed': {'type': 'boolean'},
        },
        required: [
          'week_id',
          'sleep_committed',
          'calories_committed',
          'progress',
          'fatigue',
          'fluids_committed',
          'steps_committed',
        ],
      ),
      run: _saveWeeklyAssessment,
    ),
    AppAction(
      name: 'save_body_measurements',
      description:
          'Save or update body measurements (cm) for a fitness week.',
      cardType: 'week',
      inputSchema: _schema(
        {
          'week_id': _strProp('Fitness week id.'),
          'chest': _numProp('cm', minimum: 0),
          'calves': _numProp('cm', minimum: 0),
          'waist': _numProp('cm', minimum: 0),
          'glutes': _numProp('cm', minimum: 0),
          'arm': _numProp('cm', minimum: 0),
          'thigh': _numProp('cm', minimum: 0),
        },
        required: [
          'week_id',
          'chest',
          'calves',
          'waist',
          'glutes',
          'arm',
          'thigh',
        ],
      ),
      run: _saveBodyMeasurements,
    ),

    // ── Water ──
    AppAction(
      name: 'add_water',
      description: 'Log water intake in milliliters for a date.',
      cardType: 'water',
      inputSchema: _schema(
        {
          'amount_ml': {
            'type': 'integer',
            'minimum': 1,
            'maximum': 5000,
            'description': 'Amount in ml (a glass is ~250).',
          },
          'date': _dateProp('Defaults to today.'),
        },
        required: ['amount_ml'],
      ),
      run: _addWater,
    ),
    AppAction(
      name: 'remove_water_entry',
      description:
          'Delete one water entry by id (ids come from get_today_overview).',
      cardType: 'water',
      inputSchema: _schema(
        {'entry_id': _strProp('Water entry id.')},
        required: ['entry_id'],
      ),
      run: _removeWaterEntry,
    ),
    AppAction(
      name: 'set_water_goal',
      description: 'Set the daily water goal in milliliters.',
      cardType: 'water',
      inputSchema: _schema(
        {
          'goal_ml': {
            'type': 'integer',
            'minimum': 100,
            'maximum': 10000,
            'description': 'Daily goal in ml.',
          },
        },
        required: ['goal_ml'],
      ),
      run: _setWaterGoal,
    ),

    // ── Profile ──
    AppAction(
      name: 'update_profile',
      description:
          'Update profile fields; only the provided fields change.',
      cardType: 'profile',
      inputSchema: _schema({
        'name': _strProp('Display name.'),
        'gender': {
          'type': 'string',
          'enum': ['male', 'female'],
        },
        'age': {'type': 'integer', 'minimum': 1, 'maximum': 120},
        'height_cm': _numProp('Height in cm.', minimum: 50, maximum: 300),
        'weight_kg': _numProp('Weight in kg.', minimum: 1),
      }),
      run: _updateProfile,
    ),
  ];
}

// ── Schema helpers ──

Map<String, dynamic> _schema(
  Map<String, dynamic> properties, {
  List<String> required = const [],
}) {
  return {
    'type': 'object',
    'properties': properties,
    'required': required,
    'additionalProperties': false,
  };
}

Map<String, dynamic> _strProp(String description) =>
    {'type': 'string', 'description': description};

Map<String, dynamic> _numProp(
  String description, {
  num? minimum,
  num? maximum,
}) => {
  'type': 'number',
  'description': description,
  if (minimum != null) 'minimum': minimum,
  if (maximum != null) 'maximum': maximum,
};

Map<String, dynamic> _dateProp(String description) => {
  'type': 'string',
  'format': 'date',
  'description': '$description Format YYYY-MM-DD.',
};

// ── Habit resolution ──

Future<Habit> _resolveHabit(ActionContext ctx, String ref) async {
  final habits = await ctx.db.fetchAllHabits();
  for (final h in habits) {
    if (h.id == ref) return h;
  }
  final needle = ref.toLowerCase().trim();
  final exact = habits.where((h) => h.name.toLowerCase() == needle).toList();
  if (exact.length == 1) return exact.first;
  final partial = habits
      .where((h) => h.name.toLowerCase().contains(needle))
      .toList();
  final candidates = exact.isNotEmpty ? exact : partial;
  if (candidates.isEmpty) {
    throw ActionException('NOT_FOUND', 'No habit matches "$ref"');
  }
  if (candidates.length > 1) {
    throw ActionException(
      'AMBIGUOUS',
      '"$ref" matches several habits: ${candidates.map((h) => h.name).join(', ')}',
    );
  }
  return candidates.first;
}

/// The week containing [date]; creates a Sunday-aligned week when none
/// covers it, matching the week-start convention of the week picker.
Future<({String id, bool created})> _weekForDate(
  ActionContext ctx,
  DateTime date,
) async {
  final weeks = await ctx.db.fetchAllFitnessWeeks();
  final day = DateTime(date.year, date.month, date.day);
  for (final w in weeks) {
    final start = DateTime(w.startDate.year, w.startDate.month, w.startDate.day);
    final end = DateTime(w.endDate.year, w.endDate.month, w.endDate.day);
    if (!day.isBefore(start) && !day.isAfter(end)) {
      return (id: w.id, created: false);
    }
  }
  final sunday = day.subtract(Duration(days: day.weekday % 7));
  final week = await ctx.db.createFitnessWeek(sunday);
  return (id: week.id, created: true);
}

// ── Read implementations ──

Future<Map<String, dynamic>> _getTodayOverview(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final date = parseDate(args['date'] as String?, ctx);
  final dateStr = dateOnly(date);

  final habits = await ctx.db.fetchAllHabits();
  final monthEntries = await ctx.db.fetchHabitEntriesForMonth(
    date.year,
    date.month,
  );
  final habitList = <Map<String, dynamic>>[];
  for (final h in habits) {
    final completed = monthEntries.any(
      (e) => e.habitId == h.id && dateOnly(e.date) == dateStr && e.completed,
    );
    habitList.add({
      'id': h.id,
      'name': h.name,
      'completed': completed,
      'streak': await ctx.db.fetchCurrentStreak(h.id),
    });
  }

  final waterEntries = await ctx.db.fetchWaterEntriesForDate(date);
  final waterGoal = await ctx.db.fetchWaterGoal();
  final totalMl = waterEntries.fold<int>(0, (s, e) => s + e.amountMl);

  final logs = await ctx.db.fetchDailyLogsForMonth(date.year, date.month);
  DailyLog? log;
  for (final l in logs) {
    if (dateOnly(l.date) == dateStr) log = l;
  }

  Map<String, dynamic>? fitness;
  final weeks = await ctx.db.fetchAllFitnessWeeks();
  final day = DateTime(date.year, date.month, date.day);
  for (final w in weeks) {
    final start = DateTime(w.startDate.year, w.startDate.month, w.startDate.day);
    final end = DateTime(w.endDate.year, w.endDate.month, w.endDate.day);
    if (!day.isBefore(start) && !day.isAfter(end)) {
      final nutrition = await ctx.db.fetchNutritionForWeek(w.id);
      final weights = await ctx.db.fetchWeightsForWeek(w.id);
      final steps = await ctx.db.fetchStepsForWeek(w.id);
      NutritionEntry? n;
      for (final e in nutrition) {
        if (dateOnly(e.date) == dateStr) n = e;
      }
      WeightEntry? we;
      for (final e in weights) {
        if (dateOnly(e.date) == dateStr) we = e;
      }
      StepEntry? se;
      for (final e in steps) {
        if (dateOnly(e.date) == dateStr) se = e;
      }
      fitness = {
        'week_id': w.id,
        'week_start': dateOnly(w.startDate),
        'week_end': dateOnly(w.endDate),
        'nutrition': n == null
            ? null
            : {
                'calories': n.calories,
                'protein': n.protein,
                'carbs': n.carbs,
                'fat': n.fat,
              },
        'weight_kg': we?.weight,
        'steps': se?.steps,
      };
      break;
    }
  }

  return {
    'date': dateStr,
    'habits': habitList,
    'habits_completed': habitList.where((h) => h['completed'] == true).length,
    'habits_total': habitList.length,
    'water': {
      'total_ml': totalMl,
      'goal_ml': waterGoal,
      'goal_reached': totalMl >= waterGoal,
      'entries': waterEntries
          .map(
            (e) => {
              'id': e.id,
              'amount_ml': e.amountMl,
              'created_at': e.createdAt.toIso8601String(),
            },
          )
          .toList(),
    },
    'mood_sleep': log == null
        ? null
        : {'mood': log.mood, 'sleep_hours': log.sleepHours},
    'fitness': fitness,
  };
}

Future<Map<String, dynamic>> _listHabits(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final habits = await ctx.db.fetchAllHabits();
  return {
    'habits': [
      for (final h in habits)
        {
          'id': h.id,
          'name': h.name,
          'sort_order': h.sortOrder,
          'streak': await ctx.db.fetchCurrentStreak(h.id),
        },
    ],
  };
}

Future<Map<String, dynamic>> _listFitnessWeeks(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final weeks = await ctx.db.fetchAllFitnessWeeks();
  return {
    'weeks': [
      for (final w in weeks)
        {
          'id': w.id,
          'start_date': dateOnly(w.startDate),
          'end_date': dateOnly(w.endDate),
        },
    ],
  };
}

Future<Map<String, dynamic>> _getWeekDetails(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  String? weekId = args['week_id'] as String?;
  if (weekId == null) {
    final today = ctx.clock();
    final weeks = await ctx.db.fetchAllFitnessWeeks();
    final day = DateTime(today.year, today.month, today.day);
    for (final w in weeks) {
      final start = DateTime(
        w.startDate.year,
        w.startDate.month,
        w.startDate.day,
      );
      final end = DateTime(w.endDate.year, w.endDate.month, w.endDate.day);
      if (!day.isBefore(start) && !day.isAfter(end)) {
        weekId = w.id;
        break;
      }
    }
    if (weekId == null) {
      throw ActionException(
        'NOT_FOUND',
        'No fitness week contains today; create one first',
      );
    }
  }
  final weeks = await ctx.db.fetchAllFitnessWeeks();
  final matches = weeks.where((w) => w.id == weekId).toList();
  if (matches.isEmpty) {
    throw ActionException('NOT_FOUND', 'No fitness week with id "$weekId"');
  }
  final week = matches.first;
  final nutrition = await ctx.db.fetchNutritionForWeek(weekId);
  final weights = await ctx.db.fetchWeightsForWeek(weekId);
  final steps = await ctx.db.fetchStepsForWeek(weekId);
  final assessment = await ctx.db.fetchAssessmentForWeek(weekId);
  final measurement = await ctx.db.fetchMeasurementForWeek(weekId);
  return {
    'week_id': weekId,
    'start_date': dateOnly(week.startDate),
    'end_date': dateOnly(week.endDate),
    'nutrition': [
      for (final e in nutrition)
        {
          'date': dateOnly(e.date),
          'calories': e.calories,
          'protein': e.protein,
          'carbs': e.carbs,
          'fat': e.fat,
        },
    ],
    'weights': [
      for (final e in weights) {'date': dateOnly(e.date), 'weight_kg': e.weight},
    ],
    'steps': [
      for (final e in steps) {'date': dateOnly(e.date), 'steps': e.steps},
    ],
    'assessment': assessment?.toMap(),
    'measurements': measurement == null
        ? null
        : (measurement.toMap()
          ..remove('front_photo_path')
          ..remove('back_photo_path')),
  };
}

Future<Map<String, dynamic>> _getProfile(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final p = await ctx.db.fetchUserProfile();
  return {
    'name': p.name,
    'gender': p.gender?.name,
    'age': p.age,
    'height_cm': p.heightCm,
    'weight_kg': p.weightKg,
  };
}

Future<Map<String, dynamic>> _exportBackup(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  return {'json': await ctx.db.exportToJson()};
}

// ── Habit writes ──

Future<Map<String, dynamic>> _addHabit(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final name = (args['name'] as String).trim();
  if (name.isEmpty) {
    throw ActionException('VALIDATION_ERROR', '"name" cannot be empty');
  }
  final habits = await ctx.db.fetchAllHabits();
  final habit = Habit(
    id: _uuid.v4(),
    name: name,
    sortOrder: habits.length,
    createdAt: ctx.clock(),
  );
  await ctx.db.insertHabit(habit);
  await ctx.refreshProviders();
  return {'id': habit.id, 'name': habit.name, 'streak': 0};
}

Future<Map<String, dynamic>> _renameHabit(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final habit = await _resolveHabit(ctx, args['habit'] as String);
  final newName = (args['new_name'] as String).trim();
  if (newName.isEmpty) {
    throw ActionException('VALIDATION_ERROR', '"new_name" cannot be empty');
  }
  await ctx.db.updateHabit(habit.copyWith(name: newName));
  await ctx.refreshProviders();
  return {
    'id': habit.id,
    'name': newName,
    'streak': await ctx.db.fetchCurrentStreak(habit.id),
  };
}

Future<Map<String, dynamic>> _deleteHabit(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final habit = await _resolveHabit(ctx, args['habit'] as String);
  await ctx.db.deleteHabit(habit.id);
  await ctx.refreshProviders();
  return {'deleted': true, 'id': habit.id, 'name': habit.name};
}

Future<Map<String, dynamic>> _reorderHabits(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final ordered = <Habit>[];
  for (final ref in (args['ordered_habits'] as List<dynamic>).cast<String>()) {
    ordered.add(await _resolveHabit(ctx, ref));
  }
  final all = await ctx.db.fetchAllHabits();
  if (ordered.length != all.length) {
    throw ActionException(
      'VALIDATION_ERROR',
      'ordered_habits must list every habit (${all.length} total)',
    );
  }
  await ctx.db.reorderHabits(ordered);
  await ctx.refreshProviders();
  return {'order': [for (final h in ordered) h.name]};
}

Future<Map<String, dynamic>> _setHabitCompletion(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final habit = await _resolveHabit(ctx, args['habit'] as String);
  final completed = args['completed'] as bool;
  final date = parseDate(args['date'] as String?, ctx);
  final dateStr = dateOnly(date);

  final db = await ctx.db.database;
  final existing = await db.query(
    'habit_entries',
    where: 'habit_id = ? AND date = ?',
    whereArgs: [habit.id, dateStr],
  );
  if (existing.isEmpty) {
    if (completed) {
      await db.insert('habit_entries', {
        'id': _uuid.v4(),
        'habit_id': habit.id,
        'date': dateStr,
        'completed': 1,
      });
    }
  } else {
    await db.update(
      'habit_entries',
      {'completed': completed ? 1 : 0},
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habit.id, dateStr],
    );
  }
  await ctx.refreshProviders();
  return {
    'habit_id': habit.id,
    'name': habit.name,
    'date': dateStr,
    'completed': completed,
    'streak': await ctx.db.fetchCurrentStreak(habit.id),
  };
}

Future<Map<String, dynamic>> _logMoodSleep(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final date = parseDate(args['date'] as String?, ctx);
  final log = DailyLog(
    id: _uuid.v4(),
    date: date,
    mood: args['mood'] as int,
    sleepHours: (args['sleep_hours'] as num).toDouble(),
  );
  await ctx.db.upsertDailyLog(log);
  await ctx.refreshProviders();
  return {
    'date': dateOnly(date),
    'mood': log.mood,
    'sleep_hours': log.sleepHours,
  };
}

// ── Fitness writes ──

Future<Map<String, dynamic>> _createFitnessWeek(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final start = parseDate(args['start_date'] as String?, ctx);
  final week = await ctx.db.createFitnessWeek(start);
  await ctx.refreshProviders();
  return {
    'week_id': week.id,
    'start_date': dateOnly(week.startDate),
    'end_date': dateOnly(week.endDate),
  };
}

Future<Map<String, dynamic>> _deleteFitnessWeek(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final weekId = args['week_id'] as String;
  final weeks = await ctx.db.fetchAllFitnessWeeks();
  if (!weeks.any((w) => w.id == weekId)) {
    throw ActionException('NOT_FOUND', 'No fitness week with id "$weekId"');
  }
  await ctx.db.deleteFitnessWeek(weekId);
  await ctx.refreshProviders();
  return {'deleted': true, 'week_id': weekId};
}

Future<Map<String, dynamic>> _logNutrition(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final date = parseDate(args['date'] as String?, ctx);
  final week = await _weekForDate(ctx, date);
  final entry = NutritionEntry(
    id: _uuid.v4(),
    weekId: week.id,
    date: date,
    calories: (args['calories'] as num).toDouble(),
    protein: (args['protein'] as num).toDouble(),
    carbs: (args['carbs'] as num).toDouble(),
    fat: (args['fat'] as num).toDouble(),
  );
  await ctx.db.upsertNutritionEntry(entry);
  await ctx.refreshProviders();
  final targets = await ctx.db.fetchMacroTargets();
  return {
    'date': dateOnly(date),
    'week_id': week.id,
    'week_created': week.created,
    'calories': entry.calories,
    'protein': entry.protein,
    'carbs': entry.carbs,
    'fat': entry.fat,
    'targets': targets,
  };
}

Future<Map<String, dynamic>> _setMacroTargets(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final calories = (args['calories'] as num).toDouble();
  final protein = (args['protein'] as num).toDouble();
  final carbs = (args['carbs'] as num).toDouble();
  final fat = (args['fat'] as num).toDouble();
  await ctx.db.updateMacroTargets(
    calories: calories,
    protein: protein,
    carbs: carbs,
    fat: fat,
  );
  await ctx.refreshProviders();
  return {
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
  };
}

Future<Map<String, dynamic>> _logWeight(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final date = parseDate(args['date'] as String?, ctx);
  final week = await _weekForDate(ctx, date);
  final entry = WeightEntry(
    id: _uuid.v4(),
    weekId: week.id,
    date: date,
    weight: (args['weight_kg'] as num).toDouble(),
  );
  await ctx.db.upsertWeightEntry(entry);
  await ctx.refreshProviders();
  return {
    'date': dateOnly(date),
    'week_id': week.id,
    'week_created': week.created,
    'weight_kg': entry.weight,
  };
}

Future<Map<String, dynamic>> _logSteps(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final date = parseDate(args['date'] as String?, ctx);
  final week = await _weekForDate(ctx, date);
  final entry = StepEntry(
    id: _uuid.v4(),
    weekId: week.id,
    date: date,
    steps: args['steps'] as int,
  );
  await ctx.db.upsertStepEntry(entry);
  await ctx.refreshProviders();
  final goal = await ctx.db.fetchStepGoal();
  return {
    'date': dateOnly(date),
    'week_id': week.id,
    'week_created': week.created,
    'steps': entry.steps,
    'goal': goal,
  };
}

Future<Map<String, dynamic>> _setStepGoal(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final goal = args['steps'] as int;
  await ctx.db.updateStepGoal(goal);
  await ctx.refreshProviders();
  return {'goal': goal};
}

Future<Map<String, dynamic>> _saveWeeklyAssessment(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final weekId = args['week_id'] as String;
  final weeks = await ctx.db.fetchAllFitnessWeeks();
  if (!weeks.any((w) => w.id == weekId)) {
    throw ActionException('NOT_FOUND', 'No fitness week with id "$weekId"');
  }
  final existing = await ctx.db.fetchAssessmentForWeek(weekId);
  final assessment = WeeklyAssessment(
    id: existing?.id ?? _uuid.v4(),
    weekId: weekId,
    sleepCommitted: args['sleep_committed'] as bool,
    caloriesCommitted: args['calories_committed'] as bool,
    progress: args['progress'] as String,
    fatigue: args['fatigue'] as String,
    fluidsCommitted: args['fluids_committed'] as bool,
    stepsCommitted: args['steps_committed'] as bool,
  );
  await ctx.db.upsertWeeklyAssessment(assessment);
  await ctx.refreshProviders();
  return {'week_id': weekId, 'assessment': assessment.toMap()};
}

Future<Map<String, dynamic>> _saveBodyMeasurements(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final weekId = args['week_id'] as String;
  final weeks = await ctx.db.fetchAllFitnessWeeks();
  if (!weeks.any((w) => w.id == weekId)) {
    throw ActionException('NOT_FOUND', 'No fitness week with id "$weekId"');
  }
  final existing = await ctx.db.fetchMeasurementForWeek(weekId);
  final m = BodyMeasurement(
    id: existing?.id ?? _uuid.v4(),
    weekId: weekId,
    chest: (args['chest'] as num).toDouble(),
    calves: (args['calves'] as num).toDouble(),
    waist: (args['waist'] as num).toDouble(),
    glutes: (args['glutes'] as num).toDouble(),
    arm: (args['arm'] as num).toDouble(),
    thigh: (args['thigh'] as num).toDouble(),
    frontPhotoPath: existing?.frontPhotoPath,
    backPhotoPath: existing?.backPhotoPath,
  );
  await ctx.db.upsertBodyMeasurement(m);
  await ctx.refreshProviders();
  final map = m.toMap()
    ..remove('front_photo_path')
    ..remove('back_photo_path');
  return {'week_id': weekId, 'measurements': map};
}

// ── Water writes ──

Future<Map<String, dynamic>> _addWater(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final date = parseDate(args['date'] as String?, ctx);
  final amount = args['amount_ml'] as int;
  final entry = WaterEntry(
    id: _uuid.v4(),
    date: date,
    amountMl: amount,
    createdAt: ctx.clock(),
  );
  await ctx.db.insertWaterEntry(entry);
  if (ctx.sideEffects && dateOnly(date) == dateOnly(ctx.clock())) {
    if (HealthService.isSupported) {
      await HealthService().writeWaterIntake(amount, date);
    }
    await NotificationService.instance.rescheduleAfterLog();
  }
  await ctx.refreshProviders();
  final entries = await ctx.db.fetchWaterEntriesForDate(date);
  final goal = await ctx.db.fetchWaterGoal();
  final total = entries.fold<int>(0, (s, e) => s + e.amountMl);
  return {
    'entry_id': entry.id,
    'date': dateOnly(date),
    'amount_ml': amount,
    'total_ml': total,
    'goal_ml': goal,
    'goal_reached': total >= goal,
  };
}

Future<Map<String, dynamic>> _removeWaterEntry(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final entryId = args['entry_id'] as String;
  final db = await ctx.db.database;
  final rows = await db.query(
    'water_entries',
    where: 'id = ?',
    whereArgs: [entryId],
  );
  if (rows.isEmpty) {
    throw ActionException('NOT_FOUND', 'No water entry with id "$entryId"');
  }
  await ctx.db.deleteWaterEntry(entryId);
  await ctx.refreshProviders();
  final date = rows.first['date'] as String;
  final entries = await ctx.db.fetchWaterEntriesForDate(DateTime.parse(date));
  final goal = await ctx.db.fetchWaterGoal();
  final total = entries.fold<int>(0, (s, e) => s + e.amountMl);
  return {
    'deleted': true,
    'entry_id': entryId,
    'date': date,
    'total_ml': total,
    'goal_ml': goal,
  };
}

Future<Map<String, dynamic>> _setWaterGoal(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final goal = args['goal_ml'] as int;
  await ctx.db.updateWaterGoal(goal);
  await ctx.refreshProviders();
  return {'goal_ml': goal};
}

// ── Profile write ──

Future<Map<String, dynamic>> _updateProfile(
  ActionContext ctx,
  Map<String, dynamic> args,
) async {
  final current = await ctx.db.fetchUserProfile();
  final genderStr = args['gender'] as String?;
  final updated = current.copyWith(
    name: args['name'] as String?,
    gender: genderStr == null
        ? null
        : genderStr == 'male'
        ? Gender.male
        : Gender.female,
    age: args['age'] as int?,
    heightCm: (args['height_cm'] as num?)?.toDouble(),
    weightKg: (args['weight_kg'] as num?)?.toDouble(),
  );
  await ctx.db.updateUserProfile(updated);
  return {
    'name': updated.name,
    'gender': updated.gender?.name,
    'age': updated.age,
    'height_cm': updated.heightCm,
    'weight_kg': updated.weightKg,
  };
}
