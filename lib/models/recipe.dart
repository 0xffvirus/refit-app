import 'dart:convert';
import 'food_entry.dart';

/// Something that went into a recipe, with what it adds to the whole pot.
class Ingredient {
  final String name;

  /// Null when the values were typed in for all of it.
  final double? amount;

  /// g, tbsp, tsp, or empty for pieces.
  final String unit;

  /// Which item of the pantry this is, if any.
  final String? key;
  final double calories, protein, carbs, fat;

  const Ingredient({
    required this.name,
    this.amount,
    this.unit = '',
    this.key,
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  Map<String, Object?> toJson() => {
    'name': name,
    'amount': amount,
    'unit': unit,
    'key': key,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
  };

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
    name: json['name'] as String,
    amount: (json['amount'] as num?)?.toDouble(),
    unit: json['unit'] as String,
    key: json['key'] as String?,
    calories: (json['calories'] as num).toDouble(),
    protein: (json['protein'] as num).toDouble(),
    carbs: (json['carbs'] as num).toDouble(),
    fat: (json['fat'] as num).toDouble(),
  );
}

class RecipeStep {
  final String text;

  /// How long it takes when there is something to wait for, else 0.
  final int minutes;

  /// Which ingredients are needed for it.
  final List<int> uses;

  const RecipeStep(this.text, {this.minutes = 0, this.uses = const []});

  Map<String, Object?> toJson() => {'text': text, 'minutes': minutes};

  factory RecipeStep.fromJson(Map<String, dynamic> json) =>
      RecipeStep(json['text'] as String, minutes: json['minutes'] as int);
}

class Recipe {
  final String id;
  final String name;
  final int portions;

  /// 0 when it isn't known.
  final int minutes;
  final List<Ingredient> ingredients;
  final List<RecipeStep> steps;

  /// File names in the photo store. The first is the cover and stands where
  /// the drawing would.
  final List<String> photos;

  /// Null for the recipes that come with the app.
  final DateTime? createdAt;

  const Recipe({
    required this.id,
    required this.name,
    required this.portions,
    this.minutes = 0,
    required this.ingredients,
    required this.steps,
    this.photos = const [],
    this.createdAt,
  });

  bool get isOwn => createdAt != null;

  /// One portion, added up from what went in.
  Food get portion {
    double sum(double Function(Ingredient) of) =>
        ingredients.fold(0.0, (all, i) => all + of(i)) / portions;
    return Food(
      name: name,
      calories: sum((i) => i.calories),
      protein: sum((i) => i.protein),
      carbs: sum((i) => i.carbs),
      fat: sum((i) => i.fat),
    );
  }

  Recipe copyWith({
    String? name,
    int? portions,
    int? minutes,
    List<Ingredient>? ingredients,
    List<RecipeStep>? steps,
    List<String>? photos,
  }) => Recipe(
    id: id,
    name: name ?? this.name,
    portions: portions ?? this.portions,
    minutes: minutes ?? this.minutes,
    ingredients: ingredients ?? this.ingredients,
    steps: steps ?? this.steps,
    photos: photos ?? this.photos,
    createdAt: createdAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'portions': portions,
    'minutes': minutes,
    'ingredients': jsonEncode(ingredients),
    'steps': jsonEncode(steps),
    'photos': jsonEncode(photos),
    'created_at': createdAt!.toIso8601String(),
  };

  factory Recipe.fromMap(Map<String, Object?> map) {
    List<dynamic> list(String column) =>
        jsonDecode(map[column] as String? ?? '[]') as List<dynamic>;
    final portions = map['portions'] as int;
    if (portions < 1) throw const FormatException('A recipe for nobody');
    return Recipe(
      id: map['id'] as String,
      name: map['name'] as String,
      portions: portions,
      minutes: map['minutes'] as int? ?? 0,
      ingredients: [
        for (final i in list('ingredients'))
          Ingredient.fromJson(i as Map<String, dynamic>),
      ],
      steps: [
        for (final s in list('steps'))
          RecipeStep.fromJson(s as Map<String, dynamic>),
      ],
      photos: list('photos').cast<String>().toList(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
