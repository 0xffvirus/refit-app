import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/food_entry.dart';
import '../services/database_service.dart';
import '../services/fasting_service.dart';
import '../utils/dates.dart';
import '../utils/request_sequencer.dart';

/// The food diary of one day, today unless another day is opened.
class FoodProvider extends ChangeNotifier {
  FoodProvider({DateTime Function() clock = DateTime.now}) : _clock = clock;

  final DateTime Function() _clock;
  final DatabaseService _db = DatabaseService();
  final _uuid = const Uuid();
  final _loads = RequestSequencer();
  bool _disposed = false;

  DateTime? _picked;
  List<FoodEntry> _entries = [];

  DateTime get today => FastingService.instance.dayOf(_clock());
  DateTime get date => _picked ?? today;
  List<FoodEntry> get entries => _entries;

  Food get total => _entries.fold(
    const Food(name: '', calories: 0),
    (sum, e) => Food(
      name: '',
      calories: sum.calories + e.calories,
      protein: sum.protein + e.protein,
      carbs: sum.carbs + e.carbs,
      fat: sum.fat + e.fat,
    ),
  );

  bool get _fasting => FastingService.instance.isFastDay(date);

  /// The day's meals in order. Meals logged under other names still show.
  List<String> get meals {
    final usual = _fasting
        ? const ['iftar', 'snack', 'suhoor']
        : const ['breakfast', 'lunch', 'dinner', 'snack'];
    return [
      ...usual,
      for (final meal in {for (final e in _entries) e.meal})
        if (!usual.contains(meal)) meal,
    ];
  }

  /// The meal someone is most likely logging right now.
  String get suggestedMeal {
    final now = _clock();
    if (_fasting) {
      final iftar = FastingService.instance.timesFor(date).iftar;
      final hours = now.difference(iftar).inMinutes / 60;
      if (hours < 2) return 'iftar';
      return now.hour < 12 ? 'suhoor' : 'snack';
    }
    return switch (now.hour) {
      >= 4 && < 11 => 'breakfast',
      >= 11 && < 16 => 'lunch',
      >= 18 && < 23 => 'dinner',
      _ => 'snack',
    };
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> load() async {
    final token = _loads.next();
    final entries = await _db.fetchFood(date);
    if (!_loads.isCurrent(token)) return;
    _entries = entries;
    notifyListeners();
  }

  /// Opens another day. Null follows today again.
  Future<void> setDate(DateTime? date) {
    _picked = date == null || isSameDay(date, today) ? null : date;
    return load();
  }

  Future<FoodEntry> add(Food food, {required String meal}) async {
    final entry = _entry(food, meal);
    await restore([entry]);
    return entry;
  }

  FoodEntry _entry(Food food, String meal) => FoodEntry(
    id: _uuid.v4(),
    date: date,
    meal: meal,
    name: food.name,
    calories: food.calories,
    protein: food.protein,
    carbs: food.carbs,
    fat: food.fat,
    createdAt: _clock(),
  );

  Future<void> addAll(List<Food> foods, {required String meal}) =>
      restore([for (final f in foods) _entry(f, meal)]);

  Future<void> restore(List<FoodEntry> entries) async {
    await _db.addFood(entries);
    await load();
  }

  Future<void> update(FoodEntry old, Food food) async {
    await _db.updateFood(
      FoodEntry(
        id: old.id,
        date: old.date,
        meal: old.meal,
        name: food.name,
        calories: food.calories,
        protein: food.protein,
        carbs: food.carbs,
        fat: food.fat,
        createdAt: old.createdAt,
      ),
    );
    await load();
  }

  Future<void> remove(FoodEntry entry) async {
    await _db.deleteFood(entry);
    await load();
  }

  /// Copies the previous day's foods. Returns how many there were.
  Future<int> copyYesterday() async {
    final foods = await _db.fetchFood(addDays(date, -1));
    if (foods.isEmpty) return 0;
    await restore([
      for (final f in foods)
        FoodEntry(
          id: _uuid.v4(),
          date: date,
          meal: f.meal,
          name: f.name,
          calories: f.calories,
          protein: f.protein,
          carbs: f.carbs,
          fat: f.fat,
          createdAt: _clock(),
        ),
    ]);
    return foods.length;
  }
}
