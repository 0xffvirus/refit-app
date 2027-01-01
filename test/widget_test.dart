import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/l10n/app_localizations.dart';
import 'package:habit_game/main.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/screens/settings/settings_screen.dart';
import 'package:habit_game/screens/today/today_screen.dart';
import 'package:habit_game/screens/water_tracker/water_tracking_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/tutorial_service.dart';
import 'package:habit_game/widgets/dock.dart';
import 'package:habit_game/widgets/ui.dart';
import 'package:provider/provider.dart';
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
    for (final label in ['الأكل', 'التمرين', 'التقدّم', 'اليوم']) {
      await tester.tap(
        find.descendant(of: find.byType(Dock), matching: find.text(label)),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the + splits into what can be logged', (tester) async {
    await tester.pumpWidget(refit(const MainShell()));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Add something'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Water')).last);
    await settle(tester);
    expect(find.byType(WaterTrackingScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Home asks, logs the answer, and can take it back', (
    tester,
  ) async {
    await tester.runAsync(
      () => DatabaseService().insertHabit(
        Habit(id: 'h', name: 'Read', sortOrder: 0, createdAt: DateTime(2026)),
      ),
    );
    final now = DateTime.now();
    final noon = DateTime(now.year, now.month, now.day, 12);
    await tester.pumpWidget(refit(TodayScreen(clock: () => noon)));
    await settle(tester);
    final context = tester.element(find.byType(TodayScreen));
    await tester.runAsync(
      () => Future.wait([
        context.read<HabitProvider>().initialize(),
        context.read<WaterProvider>().initialize(),
        context.read<FoodProvider>().load(),
      ]),
    );
    await settle(tester);
    Future<int> ml() async {
      final all = await tester.runAsync(
        () => DatabaseService().fetchWaterEntriesForDate(now),
      );
      return all!.fold<int>(0, (sum, e) => sum + e.amountMl);
    }

    expect(find.text('Some water?'), findsOneWidget);
    await tester.tap(find.text('Yes, 330 ml'));
    await settle(tester);
    await settle(tester);
    expect(await ml(), 330);
    expect(find.text('Some water?'), findsNothing);
    expect(find.text('0 of 1'), findsWidgets);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(await ml(), 0);
    expect(find.text('Some water?'), findsOneWidget);

    // Put off: the habit is next, and nothing is logged.
    await tester.tap(find.text('Later'));
    await settle(tester);
    expect(find.text('Some water?'), findsNothing);
    expect(await ml(), 0);
    await tester.tap(find.text('Yes, done'));
    await settle(tester);
    expect(context.mounted, isTrue);
    expect(find.text('1 of 1'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('the settings tour waits for the page, then shows', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await TutorialService.instance.reload();
    await tester.pumpWidget(
      refit(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => open(context, const SettingsScreen()),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('go'));
    await settle(tester);
    await settle(tester);
    final l = AppLocalizations.of(tester.element(find.byType(SettingsScreen)));
    expect(find.text(l.tutorialToolsCalculatorsBody), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
