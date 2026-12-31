import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/services/food_database.dart';
import 'package:habit_game/utils/dishes.dart';

Map<String, Object?> _product({Object? kcal = 60, Object? serving = '200'}) => {
  'product_name': 'Laban',
  'product_name_ar': 'لبن',
  'brands': 'Almarai, Other',
  'serving_quantity': serving,
  'nutriments': {
    'energy-kcal_100g': kcal,
    'proteins_100g': 3.2,
    'carbohydrates_100g': '4.8',
    'fat_100g': -1,
  },
};

void main() {
  test('reads a product in the language of the app', () {
    final food = parseProduct(_product(), arabic: true)!;
    expect(food.name, 'لبن · Almarai');
    expect(
      (food.calories, food.protein, food.carbs, food.fat),
      (60, 3.2, 4.8, 0),
    );
    expect((food.per100g, food.servingGrams), (true, 200));
    // 200 g of it
    expect(food.scaled(200).calories, 120);
    expect(parseProduct(_product(), arabic: false)!.name, 'Laban · Almarai');
  });

  test('skips products without a name or believable calories', () {
    expect(parseProduct(null, arabic: true), isNull);
    expect(parseProduct({'product_name': 'x'}, arabic: true), isNull);
    expect(parseProduct(_product(kcal: null), arabic: true), isNull);
    expect(parseProduct(_product(kcal: 5000), arabic: true), isNull);
    expect(
      parseProduct(
        _product()
          ..remove('product_name')
          ..remove('product_name_ar'),
        arabic: true,
      ),
      isNull,
    );
    expect(
      parseProduct(_product(serving: 0), arabic: true)!.servingGrams,
      isNull,
    );
  });

  test('finds dishes whichever way the letters are typed', () {
    expect(dishes(arabic: true, query: 'كبسه'), isNotEmpty);
    expect(dishes(arabic: false, query: 'KABSA'), isNotEmpty);
  });
}
