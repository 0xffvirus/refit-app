import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/recipe.dart';
import 'package:habit_game/utils/food_art.dart';
import 'package:habit_game/utils/pantry.dart';
import 'package:habit_game/utils/recipes.dart';

void main() {
  test('pantry values agree with their own protein, carbs and fat', () {
    for (final item in pantry) {
      final energy = item.protein * 4 + item.carbs * 4 + item.fat * 9;
      expect(
        item.calories,
        closeTo(energy, item.calories * 0.25 + 12),
        reason: item.key,
      );
    }
    expect({for (final i in pantry) i.key}.length, pantry.length);
  });

  test('every recipe of the app is whole in both languages', () {
    final english = appRecipes(arabic: false);
    final arabic = appRecipes(arabic: true);
    for (final (i, recipe) in english.indexed) {
      expect(recipe.portion.calories, inInclusiveRange(150, 900));
      expect(foodArt(recipe.name), isNot('pot'), reason: recipe.name);
      expect(foodArt(arabic[i].name), foodArt(recipe.name));
      expect(arabic[i].portion.calories, recipe.portion.calories);
      for (final step in recipe.steps) {
        expect(step.uses, everyElement(lessThan(recipe.ingredients.length)));
      }
      // What goes in is used in some step.
      expect(
        {for (final s in recipe.steps) ...s.uses}.length,
        recipe.ingredients.length,
        reason: recipe.id,
      );
    }
  });

  test('amounts are weighed by piece, spoon and gram', () {
    final eggs = pantryItem('eggs')!;
    expect(eggs.take(2, name: 'eggs').calories, 143);
    final oil = pantryItem('oil')!;
    expect(oil.take(1, name: 'oil', unit: 'tbsp').fat, 14);
    expect(oil.take(50, name: 'oil').fat, 50);
  });

  test('a recipe survives the database', () {
    final recipe = Recipe(
      id: 'r',
      name: 'كبسة',
      portions: 2,
      minutes: 30,
      ingredients: [
        pantryItem('rice')!.take(200, name: 'rice'),
        const Ingredient(name: 'sauce', calories: 80),
      ],
      steps: const [RecipeStep('Cook "it"', minutes: 5)],
      photos: const ['recipe_a.jpg'],
      createdAt: DateTime(2027),
    );
    final back = Recipe.fromMap(recipe.toMap());
    expect(back.toMap(), recipe.toMap());
    expect(back.portion.calories, (720 + 80) / 2);
    expect(back.isOwn, isTrue);
  });
}
