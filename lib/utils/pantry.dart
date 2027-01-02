import '../models/recipe.dart';

/// What recipes are made of, per 100 g as it is bought. Ordinary published
/// values, so a pot can be added up without typing any.
class PantryItem {
  final String key, ar, en;
  final String? art;
  final double calories, protein, carbs, fat;

  /// What one weighs, for things that are counted.
  final double? piece;

  /// The amount it starts with.
  final double start;

  const PantryItem(
    this.key,
    this.ar,
    this.en,
    this.art,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.start, [
    this.piece,
  ]);

  String name({required bool arabic}) => arabic ? ar : en;
  String get unit => piece == null ? 'g' : '';
  double get step => piece != null
      ? 1
      : start >= 100
      ? 50
      : 5;

  Ingredient take(double amount, {required String name, String? unit}) {
    final grams = switch (unit ?? this.unit) {
      'tbsp' => amount * 14,
      'tsp' => amount * 5,
      'g' => amount,
      _ => amount * piece!,
    };
    return Ingredient(
      name: name,
      amount: amount,
      unit: unit ?? this.unit,
      key: key,
      calories: calories * grams / 100,
      protein: protein * grams / 100,
      carbs: carbs * grams / 100,
      fat: fat * grams / 100,
    );
  }
}

const pantry = [
  PantryItem('rice', 'أرز جاف', 'Rice, dry', 'rice', 360, 7, 79, 1, 400),
  PantryItem(
    'chicken',
    'دجاج بلا جلد ولا عظم',
    'Chicken, no skin or bones',
    'chicken',
    119,
    21,
    0,
    3,
    600,
  ),
  PantryItem('beef', 'لحم مفروم', 'Minced beef', null, 215, 19, 0, 15, 500),
  PantryItem(
    'lamb',
    'لحم غنم بلا عظم',
    'Lamb, no bones',
    null,
    230,
    18,
    0,
    17,
    600,
  ),
  PantryItem('fish', 'شرائح سمك', 'Fish fillets', 'fish', 92, 19, 0, 1, 500),
  PantryItem(
    'shrimp',
    'روبيان مقشّر',
    'Shrimp, peeled',
    'fish',
    85,
    20,
    0,
    1,
    400,
  ),
  PantryItem('eggs', 'بيض', 'Eggs', 'eggs', 143, 13, 1, 10, 2, 50),
  PantryItem('tomato', 'طماطم', 'Tomatoes', 'tomato', 18, 1, 4, 0, 3, 120),
  PantryItem('onion', 'بصل', 'Onions', 'onion', 40, 1, 9, 0, 1, 110),
  PantryItem('potato', 'بطاطس', 'Potatoes', null, 77, 2, 17, 0, 2, 170),
  PantryItem('carrot', 'جزر', 'Carrots', null, 41, 1, 10, 0, 2, 60),
  PantryItem('pepper', 'فلفل رومي', 'Peppers', null, 26, 1, 6, 0, 1, 120),
  PantryItem(
    'lentils',
    'عدس جاف',
    'Lentils, dry',
    'lentils',
    352,
    25,
    63,
    1,
    250,
  ),
  PantryItem(
    'chickpeas',
    'حمص مسلوق',
    'Chickpeas, cooked',
    'lentils',
    139,
    7,
    23,
    3,
    250,
  ),
  PantryItem('tin', 'علبة فول', 'Tin of ful', 'tin', 90, 6, 14, 1, 1, 400),
  PantryItem('yoghurt', 'زبادي', 'Yoghurt', 'yoghurt', 61, 4, 5, 3, 250),
  PantryItem('milk', 'حليب', 'Milk', 'laban', 61, 3, 5, 3, 250),
  PantryItem('cheese', 'جبن أبيض', 'White cheese', null, 265, 14, 4, 21, 100),
  PantryItem(
    'wheat',
    'قمح مجروش',
    'Crushed wheat',
    'wheat',
    342,
    12,
    76,
    1,
    300,
  ),
  PantryItem('flour', 'دقيق', 'Flour', 'flour', 364, 10, 76, 1, 250),
  PantryItem(
    'pasta',
    'معكرونة جافة',
    'Pasta, dry',
    'wheat',
    371,
    13,
    75,
    2,
    250,
  ),
  PantryItem(
    'bread',
    'خبز عربي',
    'Arabic bread',
    'bread',
    275,
    9,
    56,
    1,
    2,
    65,
  ),
  PantryItem(
    'sheets',
    'ورق سمبوسة',
    'Samboosa sheets',
    'samboosa',
    299,
    7,
    53,
    6,
    12,
    15,
  ),
  PantryItem('lemon', 'ليمون', 'Lemon', 'lemon', 29, 1, 9, 0, 1, 60),
  PantryItem('herbs', 'أعشاب', 'Herbs', 'herbs', 36, 3, 6, 1, 20),
  PantryItem('oil', 'زيت أو سمن', 'Oil or ghee', 'oil', 884, 0, 0, 100, 15),
  PantryItem('sugar', 'سكر', 'Sugar', 'flour', 387, 0, 100, 0, 30),
  PantryItem('honey', 'عسل', 'Honey', 'honey', 304, 0, 82, 0, 20),
  PantryItem('dates', 'تمر', 'Dates', 'dates', 277, 2, 75, 0, 5, 20),
  PantryItem('raisins', 'زبيب', 'Raisins', 'dates', 299, 3, 79, 0, 40),
  PantryItem('nuts', 'لوز', 'Almonds', null, 579, 21, 22, 50, 30),
];

PantryItem? pantryItem(String? key) =>
    pantry.where((item) => item.key == key).firstOrNull;
