import '../providers/habit_provider.dart';
import '../providers/fitness_provider.dart';
import '../providers/water_provider.dart';
import '../services/database_service.dart';

/// Machine-readable error thrown by action validation and execution. The same
/// shape surfaces in MCP `tools/call` errors and in chat error cards.
class ActionException implements Exception {
  final String code;
  final String message;
  const ActionException(this.code, this.message);

  Map<String, dynamic> toJson() => {'code': code, 'message': message};

  @override
  String toString() => 'ActionException($code): $message';
}

/// Everything an action needs to touch the app. Providers are optional: in
/// the running app they are attached so the UI reloads after a mutation; in
/// tests only [db] is used. [sideEffects] gates HealthKit writes and
/// notification rescheduling (off in tests).
class ActionContext {
  final DatabaseService db;
  HabitProvider? habitProvider;
  FitnessProvider? fitnessProvider;
  WaterProvider? waterProvider;
  final bool sideEffects;
  final DateTime Function() clock;

  ActionContext({
    DatabaseService? db,
    this.sideEffects = true,
    DateTime Function()? clock,
  }) : db = db ?? DatabaseService(),
       clock = clock ?? DateTime.now;

  /// Reloads attached providers after a mutation so open screens reflect
  /// agent/AI writes immediately.
  Future<void> refreshProviders() async {
    if (habitProvider != null) await habitProvider!.initialize();
    if (waterProvider != null) await waterProvider!.initialize();
    if (fitnessProvider != null) {
      await fitnessProvider!.initialize();
      final active = fitnessProvider!.activeWeekId;
      if (active != null) await fitnessProvider!.loadWeekDetails(active);
    }
  }
}

/// One thing the app can do, exposed identically to external agents (MCP) and
/// the in-app AI. [inputSchema] is a JSON-Schema object; [cardType] hints how
/// the chat renders the result.
class AppAction {
  final String name;
  final String description;
  final Map<String, dynamic> inputSchema;
  final String cardType;
  final Future<Map<String, dynamic>> Function(
    ActionContext ctx,
    Map<String, dynamic> args,
  )
  run;

  const AppAction({
    required this.name,
    required this.description,
    required this.inputSchema,
    required this.cardType,
    required this.run,
  });

  Map<String, dynamic> toMcpTool() => {
    'name': name,
    'description': description,
    'inputSchema': inputSchema,
  };
}

/// Validates [args] against a small JSON-Schema subset at the boundary:
/// object type, required, property types (string/integer/number/boolean),
/// enum, minimum/maximum, and rejection of unknown properties.
void validateArgs(Map<String, dynamic> schema, Map<String, dynamic> args) {
  final properties =
      (schema['properties'] as Map<String, dynamic>?)?.cast<
        String,
        Map<String, dynamic>
      >() ??
      {};
  final required =
      (schema['required'] as List<dynamic>?)?.cast<String>() ?? const [];

  for (final key in required) {
    if (!args.containsKey(key) || args[key] == null) {
      throw ActionException('VALIDATION_ERROR', 'Missing required "$key"');
    }
  }
  for (final entry in args.entries) {
    final spec = properties[entry.key];
    if (spec == null) {
      throw ActionException(
        'VALIDATION_ERROR',
        'Unknown argument "${entry.key}"',
      );
    }
    _checkType(entry.key, entry.value, spec);
  }
}

void _checkType(String key, Object? value, Map<String, dynamic> spec) {
  if (value == null) return;
  final type = spec['type'] as String?;
  switch (type) {
    case 'string':
      if (value is! String) {
        throw ActionException('VALIDATION_ERROR', '"$key" must be a string');
      }
    case 'integer':
      if (value is! int) {
        throw ActionException('VALIDATION_ERROR', '"$key" must be an integer');
      }
    case 'number':
      if (value is! num) {
        throw ActionException('VALIDATION_ERROR', '"$key" must be a number');
      }
    case 'boolean':
      if (value is! bool) {
        throw ActionException('VALIDATION_ERROR', '"$key" must be a boolean');
      }
  }
  final enumValues = spec['enum'] as List<dynamic>?;
  if (enumValues != null && !enumValues.contains(value)) {
    throw ActionException(
      'VALIDATION_ERROR',
      '"$key" must be one of ${enumValues.join(', ')}',
    );
  }
  if (value is num) {
    final min = spec['minimum'] as num?;
    final max = spec['maximum'] as num?;
    if (min != null && value < min) {
      throw ActionException('VALIDATION_ERROR', '"$key" must be >= $min');
    }
    if (max != null && value > max) {
      throw ActionException('VALIDATION_ERROR', '"$key" must be <= $max');
    }
  }
  if (value is String && spec['format'] == 'date') {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
        DateTime.tryParse(value) == null) {
      throw ActionException(
        'VALIDATION_ERROR',
        '"$key" must be a date (YYYY-MM-DD)',
      );
    }
  }
}

/// The registry itself: ordered actions, lookup, validated execution.
class ActionRegistry {
  final List<AppAction> actions;
  final ActionContext context;

  ActionRegistry(this.actions, this.context);

  AppAction? find(String name) {
    for (final a in actions) {
      if (a.name == name) return a;
    }
    return null;
  }

  List<Map<String, dynamic>> mcpTools() =>
      actions.map((a) => a.toMcpTool()).toList();

  /// Validates input, runs the action, returns its structured result.
  /// Throws [ActionException] on any failure — callers format it.
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> args,
  ) async {
    final action = find(name);
    if (action == null) {
      throw ActionException('NOT_FOUND', 'Unknown tool "$name"');
    }
    validateArgs(action.inputSchema, args);
    try {
      return await action.run(context, args);
    } on ActionException {
      rethrow;
    } catch (e) {
      throw ActionException('INTERNAL', e.toString());
    }
  }
}

/// Shared helpers for action implementations.
String dateOnly(DateTime dt) =>
    '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

DateTime parseDate(String? date, ActionContext ctx) {
  if (date == null) return ctx.clock();
  final parsed = DateTime.tryParse(date);
  if (parsed == null) {
    throw ActionException(
      'VALIDATION_ERROR',
      'Invalid date "$date" (use YYYY-MM-DD)',
    );
  }
  return parsed;
}
