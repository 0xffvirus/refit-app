import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/l10n/app_localizations.dart';
import 'package:habit_game/models/nutrition_entry.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/models/workout.dart';
import 'package:habit_game/providers/fitness_provider.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/screens/coach/helping_screen.dart';
import 'package:habit_game/screens/plus/plus_screen.dart';
import 'package:habit_game/screens/progress/plan_screen.dart';
import 'package:habit_game/screens/progress/week_screen.dart';
import 'package:habit_game/screens/settings/look_screen.dart';
import 'package:habit_game/screens/workout/import_program_screen.dart';
import 'package:habit_game/screens/workout/programs_screen.dart';
import 'package:habit_game/screens/workout/day_screen.dart';
import 'package:habit_game/screens/workout/done_screen.dart';
import 'package:habit_game/screens/workout/exercise_screen.dart';
import 'package:habit_game/screens/workout/new_program_screen.dart';
import 'package:habit_game/screens/workout/past_workouts_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/people.dart';
import 'package:habit_game/services/pet_service.dart';
import 'package:habit_game/services/plus_service.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';
import 'people_test.dart' show FakeServer;
import 'plus_test.dart' show FakePlus;

const _items = [PlanItem(exercise: 'squat', sets: 2, reps: 6, rest: 150)];

/// What belongs to Plus, without it and with it.
void main() {
  final today = addDays(DateTime.now(), 0);
  final plus = find.byType(PlusScreen);
  late FakePlus store;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'people_key': 'k'});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    PlusService.instance = store = FakePlus();
  });
  tearDown(() async {
    PlusService.instance = PlusService();
    await PetService.instance.setOutfit(Outfit.none);
    await PetService.instance.setDen(Den.clay);
    People.instance = People();
  });

  /// Squats 40 days ago and today, and four weeks of food and weight.
  Future<void> full() async {
    final db = DatabaseService();
    await db.savePrograms(
      Program(
        split: TrainingSplit.ppl,
        kit: Kit.gym,
        days: List.filled(7, DayKind.legs),
        lists: {...Program.suggested(Kit.gym), DayKind.legs: _items},
      ),
      const [],
    );
    for (final (id, ago, kg) in [('old', 40, 90.0), ('new', 0, 100.0)]) {
      final at = addDays(today, -ago);
      await db.saveWorkout(
        Workout(
          id: id,
          date: at,
          startedAt: at,
          finishedAt: at.add(const Duration(minutes: 40)),
          day: DayKind.legs,
          items: _items,
        ),
      );
      for (var i = 0; i < 2; i++) {
        await db.saveWorkoutSet(
          WorkoutSet(
            id: '$id$i',
            workoutId: id,
            exercise: 'squat',
            weight: kg,
            reps: 6,
            createdAt: at.add(Duration(minutes: i)),
          ),
        );
      }
    }
    for (var ago = 1; ago <= 20; ago++) {
      await db.upsertNutritionEntry(
        NutritionEntry(
          id: 'n$ago',
          weekId: (await db.ensureWeek(addDays(today, -ago))).id,
          date: addDays(today, -ago),
          calories: 2000,
          protein: 100,
          carbs: 200,
          fat: 80,
        ),
      );
    }
    final fitness = FitnessProvider();
    for (var ago = 20; ago >= 0; ago -= 4) {
      await fitness.logWeight(addDays(today, -ago), 80);
    }
    await fitness.updateMacroTargets(
      calories: 2400,
      protein: 120,
      carbs: 300,
      fat: 80,
    );
  }

  Future<BuildContext> show(
    WidgetTester tester,
    Widget screen, {
    String language = 'en',
    Size size = const Size(393, 1500),
    double text = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(refit(const Scaffold(), language: language));
    await tester.pump();
    final context = tester.element(find.byType(Scaffold));
    final (workouts, fitness) = (
      context.read<WorkoutProvider>(),
      context.read<FitnessProvider>(),
    );
    await tester.runAsync(() async {
      await full();
      await workouts.load();
      await fitness.initialize();
    });
    if (!context.mounted) return context;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
    return context;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  testWidgets('only the basic program is free', (tester) async {
    await show(tester, const NewProgramScreen());
    await tap(tester, 'Upper, lower');
    expect(plus, findsOneWidget);
    Navigator.pop(tester.element(plus));
    await settle(tester);
    await tap(tester, 'Next');
    expect(find.text('3'), findsWidgets);

    store.active = true;
    await show(tester, const NewProgramScreen());
    await tap(tester, 'Upper, lower');
    expect(plus, findsNothing);
  });

  testWidgets('two programs are free', (tester) async {
    final context = await show(tester, const ProgramsScreen());
    await tap(tester, 'Import');
    expect(find.byType(ImportProgramScreen), findsOneWidget);
    Navigator.pop(tester.element(find.byType(ImportProgramScreen)));
    final workouts = context.read<WorkoutProvider>();
    await tester.runAsync(
      () => workouts.addProgram(Program.make(TrainingSplit.full, 3, Kit.gym)),
    );
    await settle(tester);
    for (final button in ['Import', 'New program']) {
      await tap(tester, button);
      expect(plus, findsOneWidget);
      Navigator.pop(tester.element(plus));
      await settle(tester);
    }

    store.active = true;
    await show(tester, const ProgramsScreen());
    await tester.runAsync(
      () => workouts.addProgram(Program.make(TrainingSplit.full, 3, Kit.gym)),
    );
    await tap(tester, 'Import');
    expect(plus, findsNothing);
  });

  testWidgets('a day is changed with Plus', (tester) async {
    await show(tester, const DayScreen(DayKind.legs));
    expect(find.text('Add an exercise'), findsNothing);
    await tap(tester, 'Change this day');
    expect(plus, findsOneWidget);

    store.active = true;
    await show(tester, const DayScreen(DayKind.legs));
    expect(find.text('Add an exercise'), findsOneWidget);
  });

  testWidgets('what to lift next comes with Plus', (tester) async {
    await show(tester, const DoneScreen('new'));
    expect(find.textContaining('102.5'), findsNothing);
    await tap(tester, 'Next time');
    expect(plus, findsOneWidget);

    store.active = true;
    await show(tester, const DoneScreen('new'));
    expect(find.textContaining('102.5'), findsOneWidget);
  });

  testWidgets('lifts of the last 30 days are free', (tester) async {
    await show(tester, const PastWorkoutsScreen());
    expect(find.text('2 sets'), findsOneWidget);
    await tap(tester, 'Workouts over 30 days ago');
    expect(plus, findsOneWidget);
    await show(tester, const ExerciseScreen('squat'));
    expect(find.text('90'), findsNothing);

    store.active = true;
    await show(tester, const PastWorkoutsScreen());
    expect(find.text('2 sets'), findsNWidgets(2));
    expect(find.text('The best of every exercise'), findsNothing);
    await show(tester, const ExerciseScreen('squat'));
    expect(find.text('90'), findsOneWidget);
  });

  testWidgets('a week stands next to the last one with Plus', (tester) async {
    await show(tester, const WeekScreen());
    expect(find.text('Next to the week before'), findsOneWidget);

    store.active = true;
    await show(tester, const WeekScreen());
    expect(find.text('Next to the week before'), findsNothing);
  });

  testWidgets('the first person to coach is free', (tester) async {
    final server = FakeServer();
    People.instance = server.people;
    await tester.runAsync(People.instance.sync);
    await show(tester, const HelpingScreen());
    await tap(tester, 'Give a code');
    expect(server.all('code'), hasLength(1));
    expect(server.all('code').single['plus'], isNull);

    server.helped = [
      {
        'link': 'l2',
        'name': 'Omar',
        'sees': ['water'],
        'days': <Object>[],
        'days_at': null,
        'unread': 0,
      },
    ];
    await tester.runAsync(People.instance.sync);
    await show(tester, const HelpingScreen());
    await tap(tester, 'Give a code');
    expect(plus, findsOneWidget);
    expect(server.all('code'), hasLength(1));

    store.active = true;
    await show(tester, const HelpingScreen());
    await tap(tester, 'Give a code');
    expect(server.all('code').last['plus'], 'user');
  });

  testWidgets('the plan follows what was eaten and weighed', (tester) async {
    var context = await show(tester, const PlanScreen());
    // 20 days at 2,000 with a weight that stays: that is what the body uses.
    expect(find.text('Your number is ready'), findsOneWidget);
    expect(find.textContaining('2,0'), findsNothing);
    await tap(tester, 'See it with Plus');
    expect(plus, findsOneWidget);

    store.active = true;
    context = await show(tester, const PlanScreen());
    if (!context.mounted) return;
    final fitness = context.read<FitnessProvider>();
    // It goes there in steps, and the carbs take the change.
    expect(find.textContaining('2,250 kcal'), findsOneWidget);
    await tap(tester, 'Use it');
    await settle(tester);
    expect(fitness.macroTargets, {
      'calories': 2250.0,
      'protein': 120.0,
      'carbs': 263.0,
      'fat': 80.0,
    });
    expect(find.text('Use it'), findsNothing);
    await tap(tester, 'Undo');
    await settle(tester);
    expect(fitness.macroTargets['calories'], 2400);
    expect(fitness.macroTargets['carbs'], 300);
    expect(find.text('Use it'), findsOneWidget);
  });

  testWidgets('everything can be tried on, and Plus keeps it', (tester) async {
    final him = PetService.instance;
    await show(tester, const LookScreen(), size: const Size(393, 852));
    await tap(tester, 'Scarf');
    await tap(tester, 'Keep it with Plus');
    expect(plus, findsOneWidget);
    expect(him.outfit, Outfit.none);

    store.active = true;
    await show(tester, const LookScreen(), size: const Size(393, 852));
    await tap(tester, 'Scarf');
    await tap(tester, 'Keep it');
    expect(him.outfit, Outfit.scarf);
    await tap(tester, 'His place');
    await tap(tester, 'Tiles');
    await tap(tester, 'Keep it');
    final again = PetService();
    await tester.runAsync(again.load);
    expect((again.outfit, again.den), (Outfit.scarf, Den.tiles));

    // Without Plus he keeps it on, and can always take it off.
    store.active = false;
    await show(tester, const LookScreen(), size: const Size(393, 852));
    await tap(tester, 'Nothing');
    await tap(tester, 'Keep it');
    expect(him.outfit, Outfit.none);
  });

  for (final language in ['en', 'ar']) {
    for (final active in [false, true]) {
      testWidgets(
        'fits a small phone with large text, $language, Plus $active',
        (tester) async {
          store.active = active;
          for (final screen in const [
            PlusScreen(),
            PlusScreen(first: true, name: 'Abdulrahman', day: '2,300 kcal'),
            PlanScreen(),
            LookScreen(),
            NewProgramScreen(),
            DayScreen(DayKind.legs),
            DoneScreen('new'),
            PastWorkoutsScreen(),
            ExerciseScreen('squat'),
            WeekScreen(),
          ]) {
            await show(
              tester,
              screen,
              language: language,
              size: const Size(320, 568),
              text: 1.6,
            );
            expect(tester.takeException(), isNull, reason: '$screen');
            expect(AppLocalizations(Locale(language)).plus, isNotEmpty);
          }
        },
      );
    }
  }
}
