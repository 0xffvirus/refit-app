import 'dart:convert';
import 'package:path/path.dart' as p;
import '../models/program.dart';
import '../models/recipe.dart';
import '../models/workout.dart';

/// Validation for JSON backups produced by [DatabaseService.exportToJson].
///
/// Kept free of sqflite so it can be unit-tested in isolation. Everything is
/// checked before the database is touched, so a bad file never wipes data.

class BackupFormatException implements Exception {
  final String message;
  const BackupFormatException(this.message);

  @override
  String toString() => 'BackupFormatException: $message';
}

enum _ColType { text, integer, real }

class _Col {
  final _ColType type;
  final bool nullable;
  final bool isDate;
  const _Col(this.type, {this.nullable = false, this.isDate = false});
}

const _text = _Col(_ColType.text);
const _textNullable = _Col(_ColType.text, nullable: true);
const _date = _Col(_ColType.text, isDate: true);
const _dateNullable = _Col(_ColType.text, isDate: true, nullable: true);
const _int = _Col(_ColType.integer);
const _intNullable = _Col(_ColType.integer, nullable: true);
const _real = _Col(_ColType.real);
const _realNullable = _Col(_ColType.real, nullable: true);

class _TableSpec {
  /// Schema version that introduced this table.
  final int sinceVersion;
  final Map<String, _Col> columns;

  /// Columns that must be present in every row. Columns with a SQL default
  /// may be omitted.
  final Set<String> required;

  /// Foreign keys: column → parent table (referencing the parent's `id`).
  final Map<String, String> references;

  const _TableSpec({
    required this.sinceVersion,
    required this.columns,
    required this.required,
    this.references = const {},
  });
}

const _specs = <String, _TableSpec>{
  'habits': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'name': _text,
      'sort_order': _int,
      'created_at': _date,
      'icon': _text,
      'color': _int,
      'weekdays': _int,
      'weekly_target': _int,
      'target': _int,
      'unit': _text,
      'reminder_minutes': _intNullable,
      'archived': _int,
    },
    required: {'id', 'name', 'sort_order', 'created_at'},
  ),
  'habit_entries': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'habit_id': _text,
      'date': _date,
      'completed': _int,
      'amount': _int,
    },
    required: {'id', 'habit_id', 'date'},
    references: {'habit_id': 'habits'},
  ),
  'daily_logs': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'date': _date,
      'mood': _int,
      'sleep_hours': _real,
      'bed': _intNullable,
      'wake': _intNullable,
      'sleep_quality': _int,
      'from_health': _int,
    },
    required: {'id', 'date', 'mood', 'sleep_hours'},
  ),
  'fitness_weeks': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'start_date': _date,
      'end_date': _date,
      'created_at': _date,
    },
    required: {'id', 'start_date', 'end_date', 'created_at'},
  ),
  'nutrition_entries': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'week_id': _text,
      'date': _date,
      'calories': _real,
      'protein': _real,
      'carbs': _real,
      'fat': _real,
      'from_health': _int,
    },
    required: {'id', 'week_id', 'date'},
    references: {'week_id': 'fitness_weeks'},
  ),
  'weight_entries': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'week_id': _text,
      'date': _date,
      'weight': _real,
      'from_health': _int,
    },
    required: {'id', 'week_id', 'date', 'weight'},
    references: {'week_id': 'fitness_weeks'},
  ),
  'weekly_assessments': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'week_id': _text,
      'sleep_committed': _int,
      'calories_committed': _int,
      'progress': _text,
      'fatigue': _text,
      'fluids_committed': _int,
      'steps_committed': _int,
    },
    required: {'id', 'week_id'},
    references: {'week_id': 'fitness_weeks'},
  ),
  'body_measurements': _TableSpec(
    sinceVersion: 1,
    columns: {
      'id': _text,
      'week_id': _text,
      'chest': _real,
      'calves': _real,
      'waist': _real,
      'glutes': _real,
      'arm': _real,
      'thigh': _real,
      'front_photo_path': _textNullable,
      'back_photo_path': _textNullable,
    },
    required: {'id', 'week_id'},
    references: {'week_id': 'fitness_weeks'},
  ),
  'macro_targets': _TableSpec(
    sinceVersion: 2,
    columns: {
      'id': _int,
      'calories': _real,
      'protein': _real,
      'carbs': _real,
      'fat': _real,
    },
    required: {'id'},
  ),
  'water_goal': _TableSpec(
    sinceVersion: 3,
    columns: {'id': _int, 'daily_goal_ml': _int},
    required: {'id'},
  ),
  'water_entries': _TableSpec(
    sinceVersion: 3,
    columns: {
      'id': _text,
      'date': _date,
      'amount_ml': _int,
      'created_at': _date,
    },
    required: {'id', 'date', 'amount_ml', 'created_at'},
  ),
  'step_entries': _TableSpec(
    sinceVersion: 4,
    columns: {'id': _text, 'week_id': _text, 'date': _date, 'steps': _int},
    required: {'id', 'week_id', 'date'},
    references: {'week_id': 'fitness_weeks'},
  ),
  'step_goal': _TableSpec(
    sinceVersion: 5,
    columns: {'id': _int, 'daily_goal': _int},
    required: {'id'},
  ),
  'user_profile': _TableSpec(
    sinceVersion: 6,
    columns: {
      'id': _int,
      'name': _textNullable,
      'gender': _textNullable,
      'age': _intNullable,
      'height_cm': _realNullable,
      'weight_kg': _realNullable,
      'onboarding_seen': _int,
      'weight_goal': _realNullable,
    },
    required: {'id'},
  ),
  'food_entries': _TableSpec(
    sinceVersion: 8,
    columns: {
      'id': _text,
      'date': _date,
      'meal': _text,
      'name': _text,
      'calories': _real,
      'protein': _real,
      'carbs': _real,
      'fat': _real,
      'created_at': _date,
    },
    required: {'id', 'date', 'meal', 'name', 'created_at'},
  ),
  'workouts': _TableSpec(
    sinceVersion: 8,
    columns: {
      'id': _text,
      'date': _date,
      'started_at': _date,
      'finished_at': _dateNullable,
      'day': _textNullable,
      'items': _text,
    },
    required: {'id', 'date', 'started_at'},
  ),
  'workout_sets': _TableSpec(
    sinceVersion: 8,
    columns: {
      'id': _text,
      'workout_id': _text,
      'exercise': _text,
      'weight': _real,
      'reps': _int,
      'created_at': _date,
    },
    required: {'id', 'workout_id', 'exercise', 'reps', 'created_at'},
    references: {'workout_id': 'workouts'},
  ),
  'fasting_days': _TableSpec(
    sinceVersion: 8,
    columns: {'id': _text, 'date': _date, 'status': _text},
    required: {'id', 'date', 'status'},
  ),
  'recipes': _TableSpec(
    sinceVersion: 9,
    columns: {
      'id': _text,
      'name': _text,
      'portions': _int,
      'minutes': _int,
      'ingredients': _text,
      'steps': _text,
      'photos': _text,
      'created_at': _date,
    },
    required: {'id', 'name', 'portions', 'ingredients', 'steps', 'created_at'},
  ),
  'saved_recipes': _TableSpec(
    sinceVersion: 9,
    columns: {'id': _text},
    required: {'id'},
  ),
  'program': _TableSpec(
    sinceVersion: 10,
    columns: {'id': _int, 'data': _text},
    required: {'id', 'data'},
  ),
  'health_workouts': _TableSpec(
    sinceVersion: 13,
    columns: {
      'id': _text,
      'kind': _text,
      'started_at': _date,
      'ended_at': _date,
    },
    required: {'id', 'kind', 'started_at', 'ended_at'},
  ),
  'other_programs': _TableSpec(
    sinceVersion: 14,
    columns: {'id': _text, 'data': _text},
    required: {'id', 'data'},
  ),
};

/// Tables included in a backup, in insertion (parent-before-child) order.
final List<String> backupTables = List.unmodifiable(_specs.keys);

/// Single-row tables (`id = 1`) that the app expects to always exist.
const Set<String> singletonTables = {
  'macro_targets',
  'water_goal',
  'step_goal',
  'user_profile',
};

/// Default rows for [singletonTables], matching the schema defaults.
const Map<String, Map<String, Object?>> singletonDefaults = {
  'macro_targets': {
    'id': 1,
    'calories': 0.0,
    'protein': 0.0,
    'carbs': 0.0,
    'fat': 0.0,
  },
  'water_goal': {'id': 1, 'daily_goal_ml': 2500},
  'step_goal': {'id': 1, 'daily_goal': 10000},
  'user_profile': {'id': 1, 'onboarding_seen': 0},
};

class ParsedBackup {
  final int version;

  /// Validated rows keyed by table. Tables absent from an older backup are
  /// absent here too.
  final Map<String, List<Map<String, Object?>>> tables;

  /// When it was made. Null when the file doesn't say.
  final DateTime? madeAt;

  const ParsedBackup({
    required this.version,
    required this.tables,
    this.madeAt,
  });

  int get workouts => tables['workouts']?.length ?? 0;

  /// The days that have anything written on them.
  Set<String> get days => {
    for (final (table, column) in const [
      ('habit_entries', 'date'),
      ('daily_logs', 'date'),
      ('food_entries', 'date'),
      ('nutrition_entries', 'date'),
      ('water_entries', 'date'),
      ('weight_entries', 'date'),
      ('step_entries', 'date'),
    ])
      for (final row in tables[table] ?? const [])
        if (row[column] case final String date when date.length >= 10)
          date.substring(0, 10),
  };

  /// The names of the photos its rows refer to.
  Set<String> get photos => {
    for (final row in tables['body_measurements'] ?? const []) ...[
      if (row['front_photo_path'] case final String path) p.basename(path),
      if (row['back_photo_path'] case final String path) p.basename(path),
    ],
    for (final row in tables['recipes'] ?? const [])
      for (final photo in Recipe.fromMap(row).photos) p.basename(photo),
  };
}

/// Decodes and validates a backup. Throws [BackupFormatException] on any
/// problem; never returns partially-valid data.
ParsedBackup parseBackup(String jsonStr, {required int currentVersion}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonStr);
  } on FormatException catch (e) {
    throw BackupFormatException('Invalid JSON: ${e.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const BackupFormatException('Backup root must be a JSON object');
  }

  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const BackupFormatException('Missing or invalid backup version');
  }
  if (version > currentVersion) {
    throw BackupFormatException(
      'Backup version $version is newer than supported ($currentVersion)',
    );
  }

  final tables = <String, List<Map<String, Object?>>>{};
  for (final entry in _specs.entries) {
    final table = entry.key;
    final spec = entry.value;
    final raw = decoded[table];
    if (raw == null) {
      if (!decoded.containsKey(table) && version < spec.sinceVersion) continue;
      throw BackupFormatException('Missing table "$table"');
    }
    if (raw is! List) {
      throw BackupFormatException('Table "$table" must be a list');
    }
    tables[table] = [
      for (var i = 0; i < raw.length; i++) _parseRow(table, spec, i, raw[i]),
    ];
  }

  _checkSingletons(tables);
  _checkPrimaryKeys(tables);
  _checkReferences(tables);
  _checkReadable(tables, 'recipes', Recipe.fromMap);
  _checkReadable(tables, 'workouts', Workout.fromMap);
  _checkReadable(tables, 'program', Program.fromMap);
  _checkReadable(tables, 'other_programs', Program.fromMap);

  return ParsedBackup(
    version: version,
    tables: tables,
    madeAt: DateTime.tryParse('${decoded['exported_at']}'),
  );
}

Map<String, Object?> _parseRow(
  String table,
  _TableSpec spec,
  int index,
  Object? raw,
) {
  final where = '$table[$index]';
  if (raw is! Map) {
    throw BackupFormatException('Row $where in "$table" must be an object');
  }

  final row = <String, Object?>{};
  for (final MapEntry(:key, :value) in raw.entries) {
    final col = spec.columns[key];
    if (key is! String || col == null) {
      throw BackupFormatException('Unknown column "$key" in $where');
    }
    row[key] = _coerce(where, key, col, value);
  }
  for (final name in spec.required) {
    if (!row.containsKey(name)) {
      throw BackupFormatException('Missing column "$name" in $where');
    }
  }
  return row;
}

Object? _coerce(String where, String name, _Col col, Object? value) {
  if (value == null) {
    if (col.nullable) return null;
    throw BackupFormatException('Column "$name" in $where cannot be null');
  }
  switch (col.type) {
    case _ColType.text:
      if (value is! String) break;
      if (col.isDate && DateTime.tryParse(value) == null) {
        throw BackupFormatException(
          'Invalid date "$value" for "$name" in $where',
        );
      }
      return value;
    case _ColType.integer:
      if (value is int) return value;
      if (value is double && value.isFinite && value == value.truncate()) {
        return value.toInt();
      }
      break;
    case _ColType.real:
      if (value is num && value.isFinite) return value.toDouble();
      break;
  }
  throw BackupFormatException(
    'Column "$name" in $where has invalid value ${jsonEncode(value)}',
  );
}

/// Some columns hold a list as text, so only reading a row shows it is whole.
void _checkReadable(
  Map<String, List<Map<String, Object?>>> tables,
  String table,
  Object Function(Map<String, dynamic>) read,
) {
  for (final row in tables[table] ?? const <Map<String, Object?>>[]) {
    try {
      read(row);
    } catch (_) {
      throw BackupFormatException('"${row['id']}" in "$table" is damaged');
    }
  }
}

void _checkSingletons(Map<String, List<Map<String, Object?>>> tables) {
  // There is no program until someone makes one.
  for (final table in {...singletonTables, 'program'}) {
    final rows = tables[table];
    if (rows == null) continue;
    if (rows.length > 1) {
      throw BackupFormatException('Table "$table" must have at most one row');
    }
    if (rows.isNotEmpty && rows.first['id'] != 1) {
      throw BackupFormatException('Table "$table" row must have id 1');
    }
  }
}

void _checkPrimaryKeys(Map<String, List<Map<String, Object?>>> tables) {
  for (final MapEntry(key: table, value: rows) in tables.entries) {
    final seen = <Object?>{};
    for (final row in rows) {
      if (!seen.add(row['id'])) {
        throw BackupFormatException(
          'Table "$table" has duplicate id "${row['id']}"',
        );
      }
    }
  }
}

void _checkReferences(Map<String, List<Map<String, Object?>>> tables) {
  for (final MapEntry(key: table, value: rows) in tables.entries) {
    for (final MapEntry(key: column, value: parent)
        in _specs[table]!.references.entries) {
      final parentIds = {for (final r in tables[parent] ?? const []) r['id']};
      for (final row in rows) {
        if (!parentIds.contains(row[column])) {
          throw BackupFormatException(
            'Table "$table" references missing $parent "${row[column]}"',
          );
        }
      }
    }
  }
}
