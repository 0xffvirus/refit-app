import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/main.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/tutorial_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      for (final tab in TabId.values) 'tutorial_${tab.name}_seen': true,
    });
    await TutorialService.instance.reload();
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
  });

  testWidgets('every tab opens in Arabic, with nothing logged yet', (
    tester,
  ) async {
    await tester.pumpWidget(refit(const MainShell(), language: 'ar'));
    await settle(tester);
    expect(find.text('اختر عادة لتبدأ'), findsNothing);

    for (final label in ['اللياقة', 'التقدّم', 'المزيد', 'اليوم']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Today logs water and habits, and water can be undone', (
    tester,
  ) async {
    await tester.runAsync(
      () => DatabaseService().insertHabit(
        Habit(id: 'h', name: 'Read', sortOrder: 0, createdAt: DateTime(2026)),
      ),
    );
    await tester.pumpWidget(refit(const MainShell()));
    await settle(tester);
    expect(find.text('Habits · 0 of 1'), findsOneWidget);

    await tester.tap(find.text('Read'));
    await settle(tester);
    expect(find.text('Habits · 1 of 1'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Add 330 ml'));
    await settle(tester);
    expect(find.textContaining('330 ml', findRichText: true), findsWidgets);
    final saved = await tester.runAsync(
      () => DatabaseService().fetchWaterEntriesForDate(DateTime.now()),
    );
    expect(saved!.single.amountMl, 330);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    final left = await tester.runAsync(
      () => DatabaseService().fetchWaterEntriesForDate(DateTime.now()),
    );
    expect(left, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
