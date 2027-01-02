import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/art/mood_faces.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/screens/fasting/fasting_screen.dart';
import 'package:habit_game/screens/fasting/fasting_settings_screen.dart';
import 'package:habit_game/screens/habit_tracker/mood_sleep_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/fasting_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

void main() {
  final fasting = FastingService.instance;
  final afternoon = DateTime(2027, 2, 19, 14, 33);

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // The letters of the test font are too wide for the hours of a day.
    final bytes = File('assets/fonts/Zain-ExtraBold.ttf').readAsBytesSync();
    final font = FontLoader('Zain')
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await font.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    fasting
      ..days = {}
      ..ramadan = true
      ..weekdays = 0
      ..warnBefore = null;
  });

  tearDown(() => fasting.ramadan = false);

  Future<HabitProvider> show(
    WidgetTester tester,
    Widget screen, {
    String language = 'en',
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(refit(screen, language: language));
    await settle(tester);
    return tester.element(find.byWidget(screen)).read<HabitProvider>();
  }

  /// A tap whose answer comes from the database.
  Future<void> press(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await settle(tester);
    await tester.tap(what);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await settle(tester);
  }

  testWidgets('the sky shows a later hour and comes back', (tester) async {
    await show(tester, FastingScreen(clock: () => afternoon));
    await show(tester, FastingScreen(clock: () => afternoon));
    expect(find.textContaining('to iftar'), findsOneWidget);
    await tester.dragFrom(const Offset(300, 250), const Offset(300, 0));
    await settle(tester);
    expect(find.textContaining('until fasting starts'), findsOneWidget);
    await tester.tap(find.text('Back to now'));
    await settle(tester);
    expect(find.textContaining('to iftar'), findsOneWidget);
  });

  testWidgets('not fasting today is one tap, with Undo', (tester) async {
    await show(tester, FastingScreen(clock: () => afternoon));
    await tester.scrollUntilVisible(
      find.text('I’m not fasting today'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await press(tester, find.text('I’m not fasting today'));
    expect(fasting.daysOwed, 1);
    await press(tester, find.text('Undo'));
    expect(fasting.daysOwed, 0);
  });

  testWidgets('a night is moved by its moon and can be undone', (tester) async {
    final today = DateTime.now();
    final habits = await show(tester, MoodSleepScreen(selectedDate: today));
    expect(find.text('Yes, like this'), findsOneWidget);
    await tester.drag(find.text('Asleep'), const Offset(-60, 0));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await settle(tester);
    final log = habits.getDailyLogForDate(today)!;
    expect(log.bed, lessThan(-60));
    expect(log.wake, 420);
    expect(log.sleepHours, (log.wake! - log.bed!) / 60);
    expect(log.mood, 0);
    await press(tester, find.text('Undo'));
    expect(habits.getDailyLogForDate(today)?.sleepHours ?? 0, 0);
  });

  testWidgets('a mood leaves the night alone', (tester) async {
    final today = DateTime.now();
    final habits = await show(tester, MoodSleepScreen(selectedDate: today));
    await press(tester, find.text('Yes, like this'));
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    await press(tester, find.byType(MoodFace).at(4));
    final log = habits.getDailyLogForDate(today)!;
    expect((log.mood, log.bed, log.wake), (5, -60, 420));
  });

  for (final language in ['en', 'ar']) {
    testWidgets('large words fit a small phone in $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      fasting.warnBefore = 30;
      for (final screen in [
        FastingScreen(clock: () => afternoon),
        FastingSettingsScreen(clock: () => afternoon),
        MoodSleepScreen(selectedDate: DateTime.now()),
      ]) {
        await show(
          tester,
          screen,
          language: language,
          size: const Size(320, 568),
        );
        for (var i = 0; i < 6; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -400));
          await settle(tester);
        }
        expect(tester.takeException(), isNull);
      }
    });
  }
}
