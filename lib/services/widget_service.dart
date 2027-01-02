import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import '../art/brand.dart';
import '../art/drawing.dart';
import '../l10n/app_localizations.dart';
import '../models/food_entry.dart';
import '../pet/pet.dart';
import '../pet/pet_painter.dart';
import '../providers/food_provider.dart';
import '../providers/habit_provider.dart';
import '../providers/water_provider.dart';
import '../utils/dates.dart';
import '../utils/dishes.dart';
import '../utils/food_art.dart';
import '../utils/habit_icons.dart';
import '../utils/world.dart';
import 'database_service.dart';
import 'fasting_service.dart';
import 'pet_service.dart';
import 'told.dart';

const _appGroupId = 'group.com.habitgame.widget';

/// The widgets of `ios/HabitGameWidget/Widgets.swift`. The names are stored
/// with the widgets people placed, so they must never change.
const _kinds = ['HabitGameWidget', 'DibsWater', 'DibsAsks'];

/// Who writes things down for the app. Each has a queue that nobody else
/// writes to, `told_widget` and `told_notice`.
const _tellers = ['widget', 'notice'];

/// How many foods the large widget offers.
const _foods = 4;

/// The name of a world in Swift and Kotlin.
final _worldNames = {
  World.water: 'water',
  World.food: 'food',
  World.move: 'move',
  World.calm: 'calm',
  World.wine: 'wine',
  World.done: 'done',
};

/// All the widgets need to know about the day, as `Day` in
/// `ios/HabitGameWidget/Day.swift` reads it. [taken] says how far each queue
/// was taken, so that nothing counts twice.
Map<String, dynamic> dayForWidgets({
  required DateTime now,
  required HabitProvider habits,
  required int waterMl,
  required int waterGoal,
  required List<Food> foods,
  required AppLocalizations l,
  required Map<String, int> taken,
  bool pet = true,
}) {
  final fasting = FastingService.instance;
  final today = fasting.dayOf(now);
  return {
    'lang': l.isArabic ? 'ar' : 'en',
    'from': fasting.dayStart(now).millisecondsSinceEpoch,
    'until': fasting.nextDayStart(now).millisecondsSinceEpoch,
    'water': {'ml': waterMl, 'goal': waterGoal, 'add': 330},
    'habits': [
      for (final h in habits.habits)
        {
          'id': h.id,
          'name': h.name,
          'ask': l.askHabit(h.name),
          'art': habitArt(h.icon, h.name),
          'world': _worldNames[habitWorld(h)],
          'days': h.isWeekly ? 127 : h.weekdays,
          'today':
              habits.isHabitCompletedOnDate(h.id, today) ||
              h.isDueOn(today) && habits.isLeftOn(h, today),
          'done': habits.isHabitCompletedOnDate(h.id, today),
          'prayer': isPrayer(h.icon, h.name),
        },
    ],
    'foods': [
      for (final f in foods)
        {
          'name': f.name,
          'art': foodArt(f.name),
          'kcal': f.calories,
          'protein': f.protein,
          'carbs': f.carbs,
          'fat': f.fat,
        },
    ],
    'fasts': [
      for (var i = 0; i < 3; i++)
        if (addDays(today, i) case final date when fasting.isFastDay(date))
          if (fasting.timesFor(date) case final times)
            {
              'from': times.suhoorEnds.millisecondsSinceEpoch,
              'to': times.iftar.millisecondsSinceEpoch,
            },
    ],
    'taken': taken,
    'pet': pet,
  };
}

/// Shows the day on the home screen and the lock screen, and takes what was
/// logged there.
class WidgetService {
  static bool get _supported => Platform.isIOS || Platform.isAndroid;

  // One at a time, so that no answer is taken twice.
  static Future<void> _queue = Future.value();

  static Future<void> _enqueue(Future<void> Function() work) =>
      _queue = _queue.then((_) => work()).catchError((Object e) {
        debugPrint('WidgetService: $e');
      });

  static Future<void> initialize() async {
    await HomeWidget.setAppGroupId(_appGroupId);
  }

  /// Takes what was logged outside the app, then shows the day as it is now.
  /// With [art] it also draws what the widgets don't have yet, which needs the
  /// app on the screen.
  static Future<void> sync({
    required HabitProvider habits,
    required WaterProvider water,
    required FoodProvider food,
    required AppLocalizations l,
    bool art = false,
  }) async {
    if (!_supported || !habits.loaded || !water.initialized) return;
    await _enqueue(() async {
      final taken = await _taken();
      final told = <Told>[];
      for (final teller in _tellers) {
        final queue = Told.read(await HomeWidget.getWidgetData('told_$teller'));
        final fresh = queue.where((t) => t.n > (taken[teller] ?? 0));
        told.addAll(fresh);
        if (fresh.isNotEmpty) taken[teller] = fresh.last.n;
      }
      told.sort((a, b) => a.at.compareTo(b.at));
      await take(told, water: water, habits: habits, food: food);

      final now = DateTime.now();
      final db = DatabaseService();
      // Another day may be open in the app.
      final drunk = await db.fetchWaterEntriesForDate(
        FastingService.instance.dayOf(now),
      );
      final day = dayForWidgets(
        now: now,
        habits: habits,
        waterMl: drunk.fold(0, (sum, e) => sum + e.amountMl),
        waterGoal: water.dailyGoalMl,
        foods: await _usual(food, l),
        l: l,
        taken: taken,
        pet: PetService.instance.mode == PetMode.full,
      );
      if (art) await _draw(day);
      await HomeWidget.saveWidgetData('day', jsonEncode(day));
      await refresh();
    });
  }

  /// Everything was deleted: nothing is shown, and what waited is dropped.
  static Future<void> clear() async {
    if (!_supported) return;
    await _enqueue(() async {
      final taken = await _taken();
      for (final teller in _tellers) {
        final queue = Told.read(await HomeWidget.getWidgetData('told_$teller'));
        if (queue.isNotEmpty) taken[teller] = queue.last.n;
        await HomeWidget.saveWidgetData('told_$teller', '[]');
      }
      await HomeWidget.saveWidgetData('day', jsonEncode({'taken': taken}));
      await refresh();
    });
  }

  static Future<void> refresh() async {
    for (final kind in _kinds) {
      await HomeWidget.updateWidget(
        androidName: kind == _kinds.first ? kind : null,
        iOSName: kind,
      );
      if (Platform.isAndroid) break;
    }
  }

  /// Writes down an answer on a notification. Runs without the app.
  static Future<void> tellNotice(Told Function(int n) told) async {
    await initialize();
    const key = 'told_notice';
    final taken = (await _taken())['notice'] ?? 0;
    final queue = [
      for (final t in Told.read(await HomeWidget.getWidgetData(key)))
        if (t.n > taken) t,
    ];
    final n = (queue.lastOrNull?.n ?? taken) + 1;
    await HomeWidget.saveWidgetData(
      key,
      jsonEncode([for (final t in queue) t.toJson(), told(n).toJson()]),
    );
    await refresh();
  }

  static Future<Map<String, dynamic>> _day() async {
    final stored = await HomeWidget.getWidgetData<String>('day');
    return stored == null ? {} : jsonDecode(stored) as Map<String, dynamic>;
  }

  static Future<Map<String, int>> _taken() async =>
      Map<String, int>.from((await _day())['taken'] as Map? ?? {});

  /// What a habit is called, for a notification that has only its id.
  static Future<String?> habitName(String id) async {
    await initialize();
    return [
      for (final h in (await _day())['habits'] as List? ?? const [])
        if (h['id'] == id) h['name'] as String,
    ].firstOrNull;
  }

  /// What is eaten most, then dishes that are common at this hour.
  static Future<List<Food>> _usual(
    FoodProvider food,
    AppLocalizations l,
  ) async {
    final foods = <String, Food>{};
    for (final f in [
      ...await DatabaseService().fetchKnownFoods(limit: _foods),
      for (final meal in [food.mealAt(DateTime.now()), 'snack', 'breakfast'])
        ...withUsual(const [], meal, arabic: l.isArabic),
    ]) {
      if (foods.length < _foods) foods.putIfAbsent(f.name, () => f);
    }
    return foods.values.toList();
  }

  // ── Pictures ──

  /// Goes up when a drawing changes, so that it is drawn again.
  static const _edition = 3;
  static final _drawn = <String>{};

  static Future<void> _draw(Map<String, dynamic> day) async {
    final names = {
      for (final h in day['habits'] as List) h['art'] as String,
      for (final f in day['foods'] as List) f['art'] as String,
      'moon',
      'glass',
      'plant',
    };
    for (final name in names) {
      await _save(
        'art_$name',
        InWorld(World.calm, paint: false, child: ObjectArt(name, size: 120)),
      );
    }
    final outfit = PetService.instance.outfit;
    final changed =
        (await HomeWidget.getWidgetData<String>('pet_outfit') ?? 'none') !=
        outfit.name;
    for (final MapEntry(key: world, value: name) in _worldNames.entries) {
      await _save(
        'pet_$name',
        CustomPaint(
          size: const Size.square(240),
          painter: PetPainter(
            Pet(x: 112, y: 228, scale: .72, flip: true, shadow: false)
              ..outfit = outfit,
            world,
          ),
        ),
        size: 240,
        again: changed,
      );
    }
    if (changed) await HomeWidget.saveWidgetData('pet_outfit', outfit.name);
    await _save(
      'symbol',
      const CustomPaint(
        size: Size.square(60),
        painter: SymbolPainter(Colors.black),
      ),
      size: 60,
    );
  }

  static Future<void> _save(
    String name,
    Widget picture, {
    double size = 120,
    bool again = false,
  }) async {
    final key = '${name}_$_edition';
    if (_drawn.contains(key) && !again) return;
    final path = await HomeWidget.getWidgetData<String>(key);
    if (again || path == null || !File(path).existsSync()) {
      await HomeWidget.renderFlutterWidget(
        picture,
        key: key,
        logicalSize: Size.square(size),
        pixelRatio: 2,
      );
    }
    _drawn.add(key);
  }
}
