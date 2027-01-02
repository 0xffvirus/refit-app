import '../utils/dates.dart';

class FoodEntry {
  final String id;
  final DateTime date;

  /// breakfast, lunch, dinner, snack, iftar or suhoor.
  final String meal;

  /// Empty for a day total that was typed before the diary existed.
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final DateTime createdAt;

  const FoodEntry({
    required this.id,
    required this.date,
    required this.meal,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': dateKey(date),
    'meal': meal,
    'name': name,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'created_at': createdAt.toIso8601String(),
  };

  factory FoodEntry.fromMap(Map<String, dynamic> map) => FoodEntry(
    id: map['id'] as String,
    date: DateTime.parse(map['date'] as String),
    meal: map['meal'] as String,
    name: map['name'] as String,
    calories: (map['calories'] as num).toDouble(),
    protein: (map['protein'] as num).toDouble(),
    carbs: (map['carbs'] as num).toDouble(),
    fat: (map['fat'] as num).toDouble(),
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

/// What a food contains: a whole portion, or 100 g of it for products found
/// in the food database.
class Food {
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  /// True when the values are for 100 g and need a weight.
  final bool per100g;

  /// The weight of one serving in grams, when known.
  final double? servingGrams;

  const Food({
    required this.name,
    required this.calories,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.per100g = false,
    this.servingGrams,
  });

  /// The values for [amount]: grams for [per100g] foods, portions otherwise.
  Food scaled(double amount) {
    final f = per100g ? amount / 100 : amount;
    return Food(
      name: name,
      calories: calories * f,
      protein: protein * f,
      carbs: carbs * f,
      fat: fat * f,
    );
  }
}
