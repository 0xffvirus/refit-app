import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/food_entry.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/recipe_provider.dart';
import 'package:habit_game/screens/food/add_food_screen.dart';
import 'package:habit_game/screens/food/barcode_screen.dart';
import 'package:habit_game/screens/recipes/recipes_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/food_database.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';

class _Products extends FoodDatabase {
  @override
  Future<Food?> product(String code, {required bool arabic}) async =>
      code == '00000000'
      ? null
      : const Food(
          name: 'Milk',
          calories: 64,
          per100g: true,
          servingGrams: 200,
        );
}

/// Long enough for a page or a sheet to arrive. The pet never rests, so
/// pumpAndSettle would wait forever.
Future<void> arrive(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
  });

  Future<T> open<T>(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(refit(screen));
    await tester.pump();
    final provider = tester.element(find.byWidget(screen)).read<T>();
    await settle(tester);
    return provider;
  }

  testWidgets('a food goes to the chosen meal, and undo takes it back', (
    tester,
  ) async {
    final diary = await open<FoodProvider>(
      tester,
      const AddFoodScreen(meal: 'lunch'),
    );
    await tester.tap(find.text('For lunch'));
    await arrive(tester);
    await tester.tap(find.text('Dinner'));
    await arrive(tester);
    expect(find.text('For dinner'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'kabsa');
    await settle(tester);
    await tester.tap(find.text('Chicken kabsa (plate)'));
    await settle(tester);
    await tester.tap(find.textContaining('Log ').last);
    await settle(tester);
    expect(diary.entries.single.meal, 'dinner');

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(diary.entries, isEmpty);
  });

  testWidgets('a scanned pack logs its serving once, and can be undone', (
    tester,
  ) async {
    late ValueChanged<String> see;
    final diary = await open<FoodProvider>(
      tester,
      BarcodeScreen(
        meal: 'lunch',
        database: _Products(),
        camera: (onCode) {
          see = onCode;
          return const SizedBox();
        },
      ),
    );
    see('6281007012345');
    await arrive(tester);
    // The camera keeps seeing the same pack.
    see('6281007012345');
    await arrive(tester);
    await tester.tap(find.text('Log 128 kcal'));
    await settle(tester);
    see('6281007012345');
    await arrive(tester);
    final entry = diary.entries.single;
    expect((entry.name, entry.meal, entry.calories), ('Milk', 'lunch', 128));

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(diary.entries, isEmpty);
  });

  testWidgets('a pack nobody knows logs nothing', (tester) async {
    late ValueChanged<String> see;
    final diary = await open<FoodProvider>(
      tester,
      BarcodeScreen(
        meal: 'lunch',
        database: _Products(),
        camera: (onCode) {
          see = onCode;
          return const SizedBox();
        },
      ),
    );
    see('00000000');
    await arrive(tester);
    expect(find.textContaining('Log '), findsNothing);
    expect(diary.entries, isEmpty);
  });

  testWidgets('write a recipe, find it in the feed and log a portion', (
    tester,
  ) async {
    final recipes = await open<RecipeProvider>(tester, const RecipesScreen());
    final diary = tester
        .element(find.byType(RecipesScreen))
        .read<FoodProvider>();
    await tester.tap(find.bySemanticsLabel('Write a recipe'));
    await arrive(tester);

    // Nothing to go on with until it has a name.
    await tester.tap(find.text('Next'));
    await arrive(tester);
    expect(find.text('What went in?'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Four eggs');
    await tester.pump();
    await tester.tap(find.text('Next'));
    await arrive(tester);
    await tester.ensureVisible(find.text('Eggs'));
    await tester.pump();
    await tester.tap(find.text('Eggs'));
    await arrive(tester);
    await tester.tap(find.text('Next'));
    await arrive(tester);
    // A step that was typed but not added still counts.
    await tester.enterText(find.byType(TextField), 'Boil them');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);
    await arrive(tester);

    final mine = recipes.own.single;
    expect(mine.name, 'Four eggs');
    expect(mine.steps.single.text, 'Boil them');
    expect(mine.portion.calories, greaterThan(0));
    expect(recipes.draft, isNull);

    // The newest stands first in the feed.
    await tester.tap(find.text('Make this'));
    await settle(tester);
    await tester.tap(find.text('Log it').last);
    await settle(tester);
    await tester.tap(find.textContaining('kcal').last);
    await settle(tester);
    final entry = diary.entries.single;
    expect(entry.name, 'Four eggs');
    expect(entry.calories, closeTo(mine.portion.calories, 0.01));
  });
}
