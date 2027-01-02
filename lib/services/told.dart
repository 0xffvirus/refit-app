import 'dart:convert';
import '../models/food_entry.dart';
import '../models/water_entry.dart';
import '../providers/food_provider.dart';
import '../providers/habit_provider.dart';
import '../providers/water_provider.dart';
import '../utils/dates.dart';
import 'fasting_service.dart';

/// Something that was answered outside the app, on a widget or on a
/// notification. They only write it down; the app puts it in the database.
///
/// The same format is written by `Told` in `ios/HabitGameWidget/Day.swift`.
class Told {
  /// Counts up within its queue, so that the app can say how far it got.
  final int n;

  /// Becomes the id of the entry: taking the same one twice changes nothing.
  final String id;
  final DateTime at;

  /// `water`, `food`, `habit`, or `undo`.
  final String kind;
  final int ml;
  final Food? food;
  final String habit;
  final bool done;

  /// For `undo`: the [id] that is taken back.
  final String of;

  const Told({
    required this.n,
    required this.id,
    required this.at,
    required this.kind,
    this.ml = 0,
    this.food,
    this.habit = '',
    this.done = true,
    this.of = '',
  });

  Map<String, dynamic> toJson() => {
    'n': n,
    'id': id,
    'at': at.millisecondsSinceEpoch,
    'kind': kind,
    if (kind == 'water') 'ml': ml,
    if (kind == 'habit') ...{'habit': habit, 'done': done},
    if (kind == 'undo') 'of': of,
    if (food case final f?)
      'food': {
        'name': f.name,
        'kcal': f.calories,
        'protein': f.protein,
        'carbs': f.carbs,
        'fat': f.fat,
      },
  };

  factory Told._fromJson(Map<String, dynamic> json) {
    final food = json['food'] as Map<String, dynamic>?;
    double number(String key) => (food![key] as num?)?.toDouble() ?? 0;
    return Told(
      n: json['n'] as int,
      id: json['id'] as String,
      at: DateTime.fromMillisecondsSinceEpoch((json['at'] as num).toInt()),
      kind: json['kind'] as String,
      ml: json['ml'] as int? ?? 0,
      habit: json['habit'] as String? ?? '',
      done: json['done'] as bool? ?? true,
      of: json['of'] as String? ?? '',
      food: food == null
          ? null
          : Food(
              name: food['name'] as String,
              calories: number('kcal'),
              protein: number('protein'),
              carbs: number('carbs'),
              fat: number('fat'),
            ),
    );
  }

  /// A queue as it was stored. One that can't be read is an empty one.
  static List<Told> read(String? stored) {
    if (stored == null || stored.isEmpty) return const [];
    try {
      return [
        for (final item in jsonDecode(stored) as List)
          Told._fromJson(item as Map<String, dynamic>),
      ];
    } catch (_) {
      return const [];
    }
  }
}

/// Puts [told] in the database, oldest first.
Future<void> take(
  List<Told> told, {
  required WaterProvider water,
  required HabitProvider habits,
  required FoodProvider food,
}) async {
  final fasting = FastingService.instance;
  final here = {for (final t in told) t.id};
  final undone = {
    for (final t in told)
      if (t.kind == 'undo') t.of,
  };
  // Only the last answer about a habit counts.
  final ticks = <(String, String), Told>{};
  for (final t in told) {
    final day = fasting.dayOf(t.at);
    switch (t.kind) {
      case 'water' when !undone.contains(t.id) && t.ml > 0:
        await water.take(
          WaterEntry(id: t.id, date: day, amountMl: t.ml, createdAt: t.at),
        );
      case 'food' when !undone.contains(t.id) && t.food != null:
        final f = t.food!;
        await food.restore([
          FoodEntry(
            id: t.id,
            date: day,
            meal: food.mealAt(t.at),
            name: f.name,
            calories: f.calories,
            protein: f.protein,
            carbs: f.carbs,
            fat: f.fat,
            createdAt: t.at,
          ),
        ]);
      case 'habit':
        ticks[(t.habit, dateKey(day))] = t;
      // What it takes back was already taken the last time.
      case 'undo' when !here.contains(t.of):
        await water.removeEntry(t.of);
        await food.removeById(t.of, day);
    }
  }
  for (final t in ticks.values) {
    final day = fasting.dayOf(t.at);
    final habit = habits.habits.where((h) => h.id == t.habit).firstOrNull;
    if (habit == null ||
        habits.isHabitCompletedOnDate(habit.id, day) == t.done) {
      continue;
    }
    await habits.setAmount(habit, day, t.done ? habit.target : 0);
  }
}
