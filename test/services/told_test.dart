import 'dart:convert';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/l10n/app_localizations.dart';
import 'package:habit_game/models/food_entry.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/told.dart';
import 'package:habit_game/services/widget_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseService();
  final now = DateTime.now();
  late WaterProvider water;
  late HabitProvider habits;
  late FoodProvider food;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (_) async => null,
        );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    water = WaterProvider();
    habits = HabitProvider();
    food = FoodProvider();
    await db.insertHabit(
      Habit(
        id: 'read',
        name: 'Reading',
        icon: 'book',
        sortOrder: 0,
        createdAt: now,
        target: 20,
        unit: 'page',
      ),
    );
    await Future.wait([water.initialize(), habits.initialize(), food.load()]);
  });

  Future<void> takeAll(List<Told> told) => take(
    // As it comes back from the widget.
    Told.read(jsonEncode([for (final t in told) t.toJson()])),
    water: water,
    habits: habits,
    food: food,
  );
  Told drink(int n, String id) =>
      Told(n: n, id: id, at: now, kind: 'water', ml: 330);
  Told tick(int n, bool done) =>
      Told(n: n, id: 't$n', at: now, kind: 'habit', habit: 'read', done: done);
  Told undo(int n, String of) =>
      Told(n: n, id: 'u$n', at: now, kind: 'undo', of: of);

  test('the same answer taken twice counts once', () async {
    await takeAll([drink(1, 'a'), drink(2, 'b')]);
    await takeAll([drink(1, 'a'), drink(2, 'b')]);
    expect(water.totalMl, 660);
  });

  test('undo works before and after the app took it', () async {
    await takeAll([drink(1, 'a'), undo(2, 'a'), drink(3, 'b')]);
    expect(water.totalMl, 330);
    await takeAll([undo(4, 'b')]);
    expect(water.totalMl, 0);
  });

  test(
    'a habit keeps its last answer, and its pages when nothing changed',
    () async {
      await takeAll([tick(1, true)]);
      expect(habits.amountOn('read', habits.today), 20);
      await takeAll([tick(2, false)]);
      expect(habits.isHabitCompletedOnDate('read', habits.today), false);

      await habits.setAmount(habits.habits.single, habits.today, 7);
      await takeAll([tick(3, true), tick(4, false)]);
      expect(habits.amountOn('read', habits.today), 7);
    },
  );

  test('food goes to the meal of its hour and can be taken back', () async {
    Told eat(int n) => Told(
      n: n,
      id: 'f',
      at: DateTime(now.year, now.month, now.day, 13),
      kind: 'food',
      food: const Food(name: 'Dates', calories: 70, carbs: 18),
    );
    await takeAll([eat(1)]);
    await takeAll([eat(1)]);
    expect(food.entries.single.meal, 'lunch');
    expect(food.total.calories, 70);
    await takeAll([undo(2, 'f')]);
    expect(food.entries, isEmpty);
  });

  test('a queue that can not be read is empty', () {
    expect(Told.read(null), isEmpty);
    expect(Told.read('{'), isEmpty);
    expect(Told.read('[{"n":1}]'), isEmpty);
  });

  test('the day for the widgets', () async {
    await takeAll([tick(1, true)]);
    final day = dayForWidgets(
      now: now,
      habits: habits,
      waterMl: 660,
      waterGoal: 2500,
      foods: const [Food(name: 'Dates', calories: 70)],
      l: AppLocalizations(const Locale('en')),
      taken: {'widget': 3},
    );
    // It has to survive the way to the widget.
    expect(jsonDecode(jsonEncode(day)), day);
    expect(day['water'], {'ml': 660, 'goal': 2500, 'add': 330});
    expect(day['taken'], {'widget': 3});
    expect(day['until'], greaterThan(now.millisecondsSinceEpoch));
    expect(day['from'], lessThanOrEqualTo(now.millisecondsSinceEpoch));
    final habit = (day['habits'] as List).single as Map;
    expect((habit['art'], habit['world']), ('bookOpen', 'calm'));
    expect(
      (habit['today'], habit['done'], habit['prayer']),
      (true, true, false),
    );
  });
}
