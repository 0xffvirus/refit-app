import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/workout.dart';
import 'package:habit_game/providers/fitness_provider.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/screens/progress/hill.dart';
import 'package:habit_game/screens/progress/body_screen.dart';
import 'package:habit_game/screens/progress/progress_screen.dart';
import 'package:habit_game/screens/progress/week_screen.dart';
import 'package:habit_game/screens/progress/weight_screen.dart';
import 'package:habit_game/screens/progress/weight_story.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:habit_game/utils/world.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';

void main() {
  final today = addDays(DateTime.now(), 0);

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final docs = await Directory.systemTemp.createTemp('refit_progress');
    addTearDown(() => docs.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => docs.path,
        );
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
  });

  Future<FitnessProvider> show(
    WidgetTester tester,
    Widget screen, {
    String language = 'en',
    Size size = const Size(393, 852),
    double text = 1,
    Future<void> Function(FitnessProvider fitness)? seed,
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
    final fitness = context.read<FitnessProvider>();
    final workouts = context.read<WorkoutProvider>();
    await tester.runAsync(() async {
      await seed?.call(fitness);
      await workouts.load();
      await fitness.initialize();
    });
    if (!context.mounted) return fitness;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
    return fitness;
  }

  Future<void> full(FitnessProvider fitness) async {
    final db = DatabaseService();
    for (final (i, kg) in [85.0, 90.0, 100.0].indexed) {
      final date = addDays(today, (i - 2) * 7);
      await db.saveWorkout(
        Workout(id: '$i', date: date, startedAt: date, finishedAt: date),
      );
      await db.saveWorkoutSet(
        WorkoutSet(
          id: '$i',
          workoutId: '$i',
          exercise: 'squat',
          weight: kg,
          reps: 5,
          createdAt: date,
        ),
      );
    }
    await fitness.logWeight(addDays(today, -40), 84);
    await fitness.logWeight(today, 80.5);
    await fitness.logSteps(today, 6240);
    await fitness.updateStepGoal(10000);
  }

  test('a short range falls back to every weight', () {
    final weight = {
      dateKey(addDays(today, -200)): 90.0,
      dateKey(addDays(today, -20)): 85.0,
      dateKey(today): 84.0,
    };
    expect(weightPoints(weight, 30).length, 2);
    expect(weightPoints(weight, 10).length, 3);
    expect(weightPoints(weight).first.$2, 90);
    expect(weightPoints({}), isEmpty);
  });

  testWidgets('the four stories', (tester) async {
    final under = ValueNotifier(World.move);
    addTearDown(under.dispose);
    await show(tester, ProgressScreen(under: under), seed: full);
    expect(find.text('Barbell squat is up 15 kg'), findsOneWidget);
    expect(find.text('From 85 kg to 100 kg in 3 workouts'), findsOneWidget);
    await tester.tap(find.text('90'));
    await settle(tester);
    expect(find.text('Barbell squat: 90 kg'), findsOneWidget);

    await tester.tap(find.text('Weight'));
    await settle(tester);
    expect(under.value, World.calm);
    expect(find.text('80.5 kg'), findsOneWidget);
    expect(find.textContaining('3.5 kg less than on'), findsOneWidget);

    await tester.tap(find.text('Steps'));
    await settle(tester);
    expect(find.text('3,760 steps to\u00a0go'), findsOneWidget);
    expect(find.text('6,240 today, about 38 min left'), findsOneWidget);
  });

  testWidgets('weight is logged with the wheel and undone', (tester) async {
    final fitness = await show(tester, const WeightScreen(), seed: full);
    await tester.tap(find.text('Log weight'));
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(-13 * 5, 0));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(fitness.latestWeight!.weight, greaterThan(80.5));
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(fitness.latestWeight!.weight, 80.5);
  });

  testWidgets('a picked weight is let go when it is deleted', (tester) async {
    final fitness = await show(tester, const WeightScreen(), seed: full);
    final hill = find.byType(Hill);
    await tester.tapAt(tester.getTopLeft(hill) + const Offset(10, 200));
    await settle(tester);
    expect(find.text('84 kg'), findsOneWidget);
    await tester.tapAt(tester.getTopRight(hill) + const Offset(-10, 200));
    await settle(tester);
    await tester.runAsync(() => fitness.removeWeight(today));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('84 kg'), findsOneWidget);
  });

  testWidgets('a measure shows the change since last time', (tester) async {
    final fitness = await show(
      tester,
      const BodyScreen(),
      seed: (fitness) async {
        final body = await fitness.bodyOf(addDays(today, -7));
        await fitness.saveBody(body.copyWith(waist: 91));
      },
    );
    expect(find.text('91'), findsOneWidget);
    await tester.tap(find.text('91'));
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(13 * 6, 0));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final waist = fitness.bodies.last.$2.waist;
    expect(waist, lessThan(91));
    expect(fitness.bodies.length, 2);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(fitness.bodies.last.$2.waist, 0);
    expect(find.text('91'), findsOneWidget);
  });

  testWidgets('the answers of a week are saved as they are tapped', (
    tester,
  ) async {
    final fitness = await show(
      tester,
      const WeekScreen(),
      size: const Size(393, 1600),
    );
    await tester.tap(find.text('Good'));
    await tester.tap(find.text('Very'));
    await settle(tester);
    final said = await tester.runAsync(() => fitness.assessmentOf(today));
    expect((said!.progress, said.fatigue), ('normal', 'high'));

    await tester.tap(find.bySemanticsLabel('The week before'));
    await settle(tester);
    expect(find.text('Last week'), findsOneWidget);
    expect(
      await tester.runAsync(() => fitness.assessmentOf(addDays(today, -7))),
      isNull,
    );
  });

  for (final language in ['en', 'ar']) {
    for (final seed in [full, null]) {
      testWidgets(
        'large text on a small phone, $language, ${seed == null ? 'empty' : 'full'}',
        (tester) async {
          const size = Size(320, 568);
          await show(
            tester,
            const ProgressScreen(),
            language: language,
            size: size,
            text: 1.6,
            seed: seed,
          );
          for (var i = 0; i < 3; i++) {
            await tester.fling(
              find.byType(PageView),
              Offset(language == 'ar' ? 250 : -250, 0),
              900,
            );
            await settle(tester);
          }
          final context = tester.element(find.byType(ProgressScreen));
          for (final screen in const [
            WeightScreen(),
            WeightLogScreen(),
            BodyScreen(),
            WeekScreen(),
          ]) {
            Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => screen),
            );
            await settle(tester);
          }
          // Anything that did not fit has failed the test by now.
          expect(find.byType(WeekScreen), findsOneWidget);
        },
      );
    }
  }
}
