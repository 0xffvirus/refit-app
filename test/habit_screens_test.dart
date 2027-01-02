import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/pet/pet_view.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/screens/habit_tracker/habit_editor_screen.dart';
import 'package:habit_game/screens/habit_tracker/habit_grid_screen.dart';
import 'package:habit_game/screens/habit_tracker/habit_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/pet_service.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';

final _today = DateTime.now();

Habit _habit({
  String name = 'Read',
  String icon = 'book',
  int target = 1,
  String unit = '',
}) => Habit(
  id: 'h',
  name: name,
  icon: icon,
  target: target,
  unit: unit,
  sortOrder: 0,
  createdAt: addDays(_today, -20),
);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    await PetService.instance.setMode(PetMode.full);
  });

  /// Opens [screen] over an empty page, with [habit] in the database.
  Future<HabitProvider> put(
    WidgetTester tester,
    Widget screen, [
    Habit? habit,
    Size size = const Size(393, 852),
    String language = 'en',
  ]) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (habit != null) {
      await tester.runAsync(() => DatabaseService().insertHabit(habit));
    }
    await tester.pumpWidget(refit(const Scaffold(), language: language));
    await tester.pump();
    final context = tester.element(find.byType(Scaffold));
    final provider = context.read<HabitProvider>();
    await tester.runAsync(provider.initialize);
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
    return provider;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  testWidgets('a ready-made habit is asked through and saved', (tester) async {
    final habits = await put(tester, const HabitEditorScreen());
    await tap(tester, 'Read');
    await settle(tester);
    expect(find.text('How long?'), findsOneWidget);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    expect(find.text('What time?'), findsOneWidget);
    await tap(tester, 'Any time');
    expect(habits.habits, isEmpty);
    await tap(tester, 'Save habit');

    final h = habits.habits.single;
    expect((h.name, h.target, h.unit), ('Read', 15, 'min'));
    expect((h.weekdays, h.reminderMinutes), (Habit.everyDay, null));
    await settle(tester);
    await settle(tester);
    expect(find.byType(HabitEditorScreen), findsNothing);
  });

  testWidgets('an own habit needs a name, and can have no amount', (
    tester,
  ) async {
    final habits = await put(tester, const HabitEditorScreen());
    await tap(tester, 'Something else');
    await tap(tester, 'Write my own');
    await tap(tester, 'Use this');
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Learn the oud');
    await tap(tester, 'Use this');
    await settle(tester);
    await tap(tester, 'Save now');

    final h = habits.habits.single;
    expect((h.name, h.target, h.unit), ('Learn the oud', 1, ''));
    await settle(tester);
    await settle(tester);
  });

  testWidgets('a reminder that is not allowed is not pretended', (
    tester,
  ) async {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => false,
    );
    final habits = await put(tester, HabitEditorScreen(habit: _habit()));
    await tester.tap(find.text('Any time'));
    await settle(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Save changes');

    expect(find.text('Notification permission denied'), findsOneWidget);
    expect(find.byType(HabitEditorScreen), findsOneWidget);
    expect(find.text('Any time'), findsOneWidget);
    expect(habits.habits, isEmpty);
  });

  testWidgets('editing opens on the last page and keeps the history', (
    tester,
  ) async {
    final habit = _habit(target: 15, unit: 'min');
    final habits = await put(tester, HabitEditorScreen(habit: habit), habit);
    await tester.runAsync(() => habits.setAmount(habit, _today, 15));
    await settle(tester);
    expect(find.text('Like this?'), findsOneWidget);

    await tester.tap(find.text('Read'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Read more');
    await tap(tester, 'Use this');
    await tap(tester, 'Save changes');
    expect(habits.habits.single.name, 'Read more');
    expect(habits.progressOn(habits.habits.single, _today), 15);
    await settle(tester);
    await settle(tester);
  });

  testWidgets('a tap fills the band, and undo empties it', (tester) async {
    final habit = _habit();
    final habits = await put(tester, const HabitGridScreen(), habit);
    await tap(tester, 'Read');
    expect(habits.progressOn(habit, _today), 1);
    expect(find.text('Read, done'), findsOneWidget);
    await tap(tester, 'Undo');
    expect(habits.progressOn(habit, _today), 0);
  });

  testWidgets('dragging logs a part, and undo takes it back', (tester) async {
    final habit = _habit(target: 30, unit: 'min');
    final habits = await put(tester, const HabitGridScreen(), habit);
    await tester.timedDrag(
      find.text('Read'),
      const Offset(190, 0),
      const Duration(milliseconds: 400),
    );
    await settle(tester);
    final some = habits.progressOn(habit, _today);
    expect(some, allOf(greaterThan(5), lessThan(25)));
    expect(some % 5, 0);
    await tap(tester, 'Undo');
    expect(habits.progressOn(habit, _today), 0);
  });

  testWidgets('a forgotten day can be filled in', (tester) async {
    final habit = _habit();
    final habits = await put(tester, const HabitScreen('h'), habit);
    final day = addDays(_today, -3);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await settle(tester);
    await tester.tap(find.text('${day.day}').last);
    await settle(tester);
    expect(habits.progressOn(habit, day), 1);
    expect(habits.progressOn(habit, _today), 0);
  });

  testWidgets('an archived habit keeps its days and comes back', (
    tester,
  ) async {
    final habit = _habit();
    final habits = await put(tester, const HabitScreen('h'), habit);
    await tester.runAsync(() => habits.setAmount(habit, _today, 1));
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await settle(tester);
    await tap(tester, 'Archive');
    expect(habits.habits, isEmpty);
    expect(find.byType(HabitScreen), findsNothing);

    await tap(tester, 'Undo');
    expect(habits.progressOn(habits.habits.single, _today), 1);
  });

  testWidgets('deleting asks first', (tester) async {
    final habits = await put(tester, const HabitScreen('h'), _habit());
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await settle(tester);
    await tap(tester, 'Delete');
    expect(habits.habits, hasLength(1));
    await tap(tester, 'Delete');
    expect([...habits.habits, ...habits.archivedHabits], isEmpty);
    expect(find.byType(HabitScreen), findsNothing);
  });

  testWidgets('the pet stays away from Quran', (tester) async {
    final quran = _habit(name: 'Quran', icon: 'quran');
    await put(tester, const HabitScreen('h'), quran);
    expect(find.byType(PetView), findsNothing);
    await tap(tester, 'I did it today');
    expect(find.byType(PetView), findsNothing);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('large text on a small phone breaks nothing ($language)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final habit = _habit(target: 30, unit: 'min');
      for (final (i, screen) in [
        const HabitGridScreen(),
        const HabitGridScreen(month: true),
        const HabitScreen('h'),
        const HabitEditorScreen(),
        for (final page in HabitPage.values)
          HabitEditorScreen(habit: habit, page: page),
      ].indexed) {
        await put(
          tester,
          screen,
          i == 0 ? habit : null,
          const Size(320, 568),
          language,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
