import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/main.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/screens/progress/progress_screen.dart';
import 'package:habit_game/screens/settings/parts_screen.dart';
import 'package:habit_game/screens/settings/reminders_screen.dart';
import 'package:habit_game/screens/today/today_screen.dart';
import 'package:habit_game/screens/workout/live_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/fasting_service.dart';
import 'package:habit_game/services/parts.dart';
import 'package:habit_game/services/plus_service.dart';
import 'package:habit_game/widgets/day_bar.dart';
import 'package:habit_game/widgets/dock.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';
import 'plus_test.dart' show FakePlus;

void main() {
  final parts = Parts.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    await parts.load();
  });
  tearDown(() async {
    SharedPreferences.setMockInitialValues({});
    await parts.load();
  });

  Finder inDock(String label) =>
      find.descendant(of: find.byType(Dock), matching: find.text(label));

  test(
    'everything is shown until somebody chooses, and a choice is kept',
    () async {
      expect((parts.chosen, AppPart.values.every(parts.shows)), (false, true));
      await parts.only({AppPart.workout, AppPart.body});
      await parts.set(AppPart.water, true);
      await parts.load();
      expect(parts.chosen, isTrue);
      expect(Parts.all.where(parts.shows), [
        AppPart.water,
        AppPart.workout,
        AppPart.body,
      ]);
    },
  );

  test('no day is fasted while fasting is hidden, and it comes back', () async {
    final fasting = FastingService()..weekdays = 127;
    final day = DateTime(2027, 1, 4);
    expect((fasting.enabled, fasting.isFastDay(day)), (true, true));
    await parts.set(AppPart.fasting, false);
    expect((fasting.enabled, fasting.isFastDay(day)), (false, false));
    await parts.set(AppPart.fasting, true);
    expect(fasting.isFastDay(day), isTrue);
  });

  testWidgets('a part goes away with its tab, and Undo brings it back', (
    tester,
  ) async {
    await tester.pumpWidget(refit(const PartsScreen()));
    await settle(tester);
    expect(inDock('Food'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Food'));
    await settle(tester);
    expect(parts.shows(AppPart.food), isFalse);
    expect(inDock('Food'), findsNothing);
    expect(find.text('Hidden: Food. What you logged is kept.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(inDock('Food'), findsOneWidget);
  });

  testWidgets('a habit that is hidden does not ring', (tester) async {
    await tester.runAsync(
      () => DatabaseService().insertHabit(
        Habit(
          id: 'h',
          name: 'Read',
          sortOrder: 0,
          createdAt: DateTime(2026),
          reminderMinutes: 600,
        ),
      ),
    );
    await tester.pumpWidget(refit(const PartsScreen()));
    await settle(tester);
    final habits = tester
        .element(find.byType(PartsScreen))
        .read<HabitProvider>();
    await tester.runAsync(habits.initialize);
    expect(reminderCountOf(habits, FastingService.instance), 1);
    await tester.tap(find.bySemanticsLabel('Habits'));
    await settle(tester);
    expect(reminderCountOf(habits, FastingService.instance), 0);
    expect(find.textContaining('it won’t remind you'), findsOneWidget);
  });

  testWidgets('Home asks about the workout of the day', (tester) async {
    await parts.only({AppPart.workout});
    final now = DateTime.now();
    final noon = DateTime(now.year, now.month, now.day, 12);
    await tester.pumpWidget(refit(TodayScreen(clock: () => noon)));
    await settle(tester);
    final context = tester.element(find.byType(TodayScreen));
    final workouts = context.read<WorkoutProvider>();
    await tester.runAsync(
      () => Future.wait([
        context.read<HabitProvider>().initialize(),
        context.read<WaterProvider>().initialize(),
        context.read<FoodProvider>().load(),
        workouts.load(),
      ]),
    );
    await settle(tester);
    // Only what was picked is asked about and counted.
    expect(find.text('Make your week'), findsOneWidget);
    expect(find.byType(FillBar), findsOneWidget);

    await tester.runAsync(
      () => workouts.saveProgram(
        Program(
          split: TrainingSplit.ppl,
          kit: Kit.gym,
          days: List.filled(7, DayKind.push),
          lists: Program.suggested(Kit.gym),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Push day?'), findsOneWidget);
    expect(find.textContaining('5 exercises.'), findsOneWidget);
    expect(find.text('0 of 7 this week'), findsWidgets);
    await tester.tap(find.text('Start'));
    await settle(tester);
    expect(find.byType(LiveScreen), findsOneWidget);
    expect(workouts.active?.day, DayKind.push);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('Progress tells about what is shown', (tester) async {
    await parts.only({AppPart.water, AppPart.workout});
    await tester.pumpWidget(refit(const ProgressScreen()));
    await settle(tester);
    expect(find.text('Lifts'), findsOneWidget);
    expect(find.text('Steps'), findsNothing);
    await tester.tap(find.text('Water'));
    await settle(tester);
    expect(find.text('0 ml today'), findsOneWidget);
    await tester.runAsync(() => parts.set(AppPart.water, false));
    await settle(tester);
    expect(find.text('Water'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final tells in [false, true]) {
    for (final language in ['en', 'ar']) {
      testWidgets('the + has room on a small phone, $language, told $tells', (
        tester,
      ) async {
        final plus = PlusService.instance;
        PlusService.instance = FakePlus();
        addTearDown(() => PlusService.instance = plus);
        addTearDown(tester.view.reset);
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        const all = [
          AppPart.water,
          AppPart.food,
          AppPart.habits,
          AppPart.workout,
        ];
        for (var n = 0; n <= all.length; n++) {
          await tester.runAsync(() => parts.only(all.take(n).toSet()));
          final picked = <Drop>[];
          await tester.pumpWidget(
            refit(
              Scaffold(
                body: Dock(
                  key: ValueKey(n),
                  index: 0,
                  onTab: (_) {},
                  onDrop: picked.add,
                  canTell: tells,
                ),
              ),
              language: language,
            ),
          );
          await tester.pump();
          final plusButton = find.bySemanticsLabel(
            language == 'en' ? 'Add something' : 'أضف شيئاً',
          );
          if (n == 0 && !tells) {
            expect(plusButton, findsNothing);
            continue;
          }
          final drops = [
            if (tells) Drop.tell,
            ...[Drop.water, Drop.food, Drop.habit, Drop.workout].take(n),
          ];
          // Each one can be reached, inside the screen and beside the others.
          final state = tester.state(find.byType(Dock)) as dynamic;
          final spots = <Rect>[];
          for (final drop in drops) {
            await tester.tap(plusButton);
            await settle(tester);
            final (Offset at, double size) = state.spotOf(drop);
            final rect = Rect.fromCircle(center: at, radius: size);
            expect(rect.left, greaterThanOrEqualTo(4), reason: '$drop $n');
            expect(rect.right, lessThanOrEqualTo(316), reason: '$drop $n');
            for (final other in spots) {
              expect(
                (other.center - at).distance,
                greaterThan(other.width / 2 + size),
                reason: '$drop $n',
              );
            }
            spots.add(rect);
            await tester.tapAt(at);
            await settle(tester);
            expect(picked.last, drop);
          }
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('the tabs are those of the parts', (tester) async {
    await parts.only({AppPart.water, AppPart.habits});
    await tester.pumpWidget(refit(const MainShell()));
    await settle(tester);
    for (final (label, count) in [
      ('Today', 1),
      ('Food', 0),
      ('Workout', 0),
      ('Progress', 1),
    ]) {
      expect(inDock(label), findsNWidgets(count), reason: label);
    }
    await tester.tap(inDock('Progress'));
    await settle(tester);
    expect(find.text('Your week'), findsOneWidget);
    // Hidden while it is open: back to Home, not to nothing.
    await tester.runAsync(() => parts.only({AppPart.sleep}));
    await settle(tester);
    expect(inDock('Progress'), findsNothing);
    // A bar writes its words once for each side of what is filled.
    expect(find.text('See the whole day'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
