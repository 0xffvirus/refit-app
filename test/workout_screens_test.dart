import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/card_look.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/models/workout.dart';
import 'package:habit_game/pet/pet.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/screens/workout/day_screen.dart';
import 'package:habit_game/screens/workout/done_screen.dart';
import 'package:habit_game/screens/workout/exercise_screen.dart';
import 'package:habit_game/screens/workout/import_program_screen.dart';
import 'package:habit_game/screens/workout/library_screen.dart';
import 'package:habit_game/screens/workout/live_screen.dart';
import 'package:habit_game/screens/workout/new_program_screen.dart';
import 'package:habit_game/screens/workout/past_workouts_screen.dart';
import 'package:habit_game/screens/workout/programs_screen.dart';
import 'package:habit_game/screens/workout/share_screen.dart';
import 'package:habit_game/screens/workout/workout_tab.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/utils/world.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';

const _items = [
  PlanItem(exercise: 'squat', sets: 2, reps: 6, rest: 150),
  PlanItem(exercise: 'plank', sets: 1, reps: 30, rest: 60),
];

/// As the app writes it, with spaces that don't break.
const wordsOf100x6 = '\u2066100\u00a0×\u00a06\u2069';

/// Legs every day, so that it does not matter when the tests run.
final _program = Program(
  split: TrainingSplit.ppl,
  kit: Kit.gym,
  days: List.filled(7, DayKind.legs),
  lists: {...Program.suggested(Kit.gym), DayKind.legs: _items},
);

final _old = () {
  final at = DateTime.now().subtract(const Duration(days: 7));
  return Workout(
    id: 'old',
    date: at,
    startedAt: at,
    finishedAt: at.add(const Duration(minutes: 40)),
    day: DayKind.legs,
    items: _items,
  );
}();

Future<void> _seed() async {
  final db = DatabaseService();
  await db.savePrograms(_program, const []);
  final at = _old.startedAt;
  await db.saveWorkout(_old);
  for (var i = 0; i < 2; i++) {
    await db.saveWorkoutSet(
      WorkoutSet(
        id: 's$i',
        workoutId: 'old',
        exercise: 'squat',
        weight: 100,
        reps: 6 - i,
        createdAt: at.add(Duration(minutes: 5 * i)),
      ),
    );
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

  Future<WorkoutProvider> put(
    WidgetTester tester,
    Widget screen, {
    bool seed = true,
    String language = 'en',
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (seed) await tester.runAsync(_seed);
    await tester.pumpWidget(refit(const Scaffold(), language: language));
    await tester.pump();
    final context = tester.element(find.byType(Scaffold));
    final provider = context.read<WorkoutProvider>();
    await tester.runAsync(provider.load);
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
    return provider;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  testWidgets('three questions make a week', (tester) async {
    final provider = await put(tester, const WorkoutTab(), seed: false);
    await tester.tap(find.widgetWithText(GestureDetector, 'Make your week'));
    await settle(tester);
    await settle(tester);
    await tap(tester, 'Upper, lower');
    await tap(tester, 'Next');
    await tap(tester, '3');
    await tap(tester, 'Next');
    await tap(tester, 'Just dumbbells');
    await tap(tester, 'Next');
    // Monday is free; a tap gives it the first kind.
    await tap(tester, 'Monday');
    await tap(tester, 'Use this program');
    await settle(tester);
    final program = provider.program!;
    expect(program.kit, Kit.dumbbells);
    expect(program.days.take(5), [
      DayKind.upper,
      DayKind.upper,
      DayKind.lower,
      DayKind.rest,
      DayKind.upper,
    ]);
    expect(find.byType(NewProgramScreen), findsNothing);
  });

  testWidgets('a workout, set by set, until it is over', (tester) async {
    final provider = await put(tester, const WorkoutTab());
    await tap(tester, 'Start legs');
    await settle(tester);
    expect(find.text('Same as last time'), findsOneWidget);

    await tap(tester, 'Done');
    final workout = provider.active!;
    expect(provider.setsOf(workout.id).single.weight, 100);
    expect(provider.rest, isNotNull);
    expect(find.text('Then set 2'), findsOneWidget);

    // Undo goes back to the set that was taken back.
    await tap(tester, 'Undo');
    expect(provider.setsOf(workout.id), isEmpty);
    expect(provider.rest, isNull);

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    expect(find.text('A new best'), findsOneWidget);
    await tester.tap(find.text('Done'));
    for (var i = 0; i < 40 && find.text('New record').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(
      await most(tester, Joint.oh, const Duration(seconds: 1)),
      greaterThan(0.5),
    );
    expect(provider.setsOf(workout.id).single.weight, 102.5);
    expect(find.text('New record'), findsOneWidget);
    expect(
      await most(tester, Joint.joy, const Duration(milliseconds: 1700)),
      greaterThan(0.5),
    );
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);

    await tap(tester, 'Go now');
    await tap(tester, 'Done');
    await tap(tester, 'Go now');
    expect(find.text('Plank'), findsOneWidget);
    expect(find.text('0:30'), findsOneWidget);
    await tap(tester, 'Done');
    await settle(tester);

    expect(find.byType(DoneScreen), findsOneWidget);
    expect(provider.active, isNull);
    expect(find.text('Legs, done.'), findsWidgets);

    // The last set can be taken back too, and the workout goes on.
    await tap(tester, 'Undo');
    await settle(tester);
    expect(provider.setsOf(workout.id), hasLength(2));
    expect(provider.active?.id, workout.id);
    expect(find.byType(LiveScreen), findsOneWidget);
    expect(find.text('Plank'), findsOneWidget);
  });

  testWidgets('the card to share is made to taste, and stays so', (
    tester,
  ) async {
    await put(tester, const DoneScreen('old'));
    await tap(tester, 'Share');
    WorkoutCard card() => tester.widget(find.byType(WorkoutCard));
    Finder on(String text) => find.descendant(
      of: find.byType(WorkoutCard),
      matching: find.text(text),
    );
    expect(on('Legs, done.'), findsOneWidget);
    expect(on('1,100'), findsOneWidget);
    expect(on('40'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Colour: Pink'));
    await settle(tester);
    await tap(tester, 'Exercises');
    await tap(tester, 'Square');
    expect(on('Barbell squat'), findsOneWidget);
    expect(on(wordsOf100x6), findsOneWidget);

    // No weight is left anywhere on the card once it is hidden.
    await tester.ensureVisible(find.text('The weight'));
    await settle(tester);
    await tap(tester, 'The weight');
    expect(on('1,100'), findsNothing);
    expect(on(wordsOf100x6), findsNothing);
    expect(on('2 sets'), findsOneWidget);
    expect(card().look.shape, CardShape.square);

    final again = (await tester.runAsync(CardLook.load))!;
    expect(again.world, World.move);
    expect(again.art, CardArt.list);
    expect(again.shape, CardShape.square);
    expect(again.hidden, {CardPart.weight});

    // What is sent is as large as a post.
    final image = (await tester.runAsync(
      () => tester
          .renderObject<RenderRepaintBoundary>(
            find
                .ancestor(
                  of: find.byType(WorkoutCard),
                  matching: find.byType(RepaintBoundary),
                )
                .first,
          )
          .toImage(pixelRatio: 3),
    ))!;
    addTearDown(image.dispose);
    expect((image.width, image.height), (1080, 1080));
  });

  testWidgets('a run is logged in minutes', (tester) async {
    await tester.runAsync(() async {
      await _seed();
      await DatabaseService().savePrograms(
        Program(
          split: _program.split,
          kit: _program.kit,
          days: _program.days,
          lists: {
            ..._program.lists,
            DayKind.legs: const [
              PlanItem(exercise: 'running', sets: 1, reps: 1200, rest: 60),
            ],
          },
        ),
        const [],
      );
    });
    final provider = await put(tester, const WorkoutTab(), seed: false);
    await tap(tester, 'Start legs');
    await settle(tester);
    expect(find.text('20:00'), findsOneWidget);
    final workout = provider.active!;
    await tap(tester, 'Done');
    await settle(tester);
    expect(provider.setsOf(workout.id).single.reps, 1200);
    expect(provider.volumeOf(workout.id), 0);
  });

  testWidgets('Done on the lock screen doesn’t log during a rest', (
    tester,
  ) async {
    final provider = await put(tester, const WorkoutTab());
    await tap(tester, 'Start legs');
    await settle(tester);
    Future<void> done() async {
      // It answers only after the set was written, which needs the pumps.
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'dibs/live',
        const StandardMethodCodec().encodeMethodCall(const MethodCall('done')),
        (_) {},
      );
      await settle(tester);
    }

    await done();
    final workout = provider.active!;
    expect(provider.setsOf(workout.id), hasLength(1));
    expect(provider.restLeft, greaterThan(Duration.zero));
    await done();
    expect(provider.setsOf(workout.id), hasLength(1));
    provider.setRest(0);
    await done();
    expect(provider.setsOf(workout.id), hasLength(2));
  });

  testWidgets('a workout opened by mistake leaves nothing', (tester) async {
    final provider = await put(tester, const WorkoutTab());
    await tap(tester, 'Start legs');
    await settle(tester);
    expect(provider.active, isNotNull);
    await tester.tap(find.bySemanticsLabel('Close'));
    await settle(tester);
    expect(provider.active, isNull);
  });

  testWidgets('without a program it asks what is next', (tester) async {
    final provider = await put(tester, const WorkoutTab(), seed: false);
    await tap(tester, 'Start without a program');
    await settle(tester);
    await tap(tester, 'Add an exercise');
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'zercher');
    await settle(tester);
    await tap(tester, 'Add “zercher”');
    await settle(tester);
    for (var i = 0; i < 3; i++) {
      await tap(tester, 'Done');
      if (i < 2) await tap(tester, 'Go now');
    }
    expect(find.text('What next?'), findsOneWidget);
    expect(provider.setsOf(provider.active!.id), hasLength(3));
    await tap(tester, 'Finish');
    await settle(tester);
    expect(find.byType(DoneScreen), findsOneWidget);
  });

  testWidgets('a day is changed, and changed back', (tester) async {
    final provider = await put(tester, const DayScreen(DayKind.legs));
    List<String> day() => [
      for (final i in provider.program!.listOf(DayKind.legs)) i.exercise,
    ];
    await tap(tester, 'Barbell squat');
    await tester.tap(find.bySemanticsLabel('More').first);
    await settle(tester);
    expect(provider.program!.listOf(DayKind.legs).first.sets, 3);
    await tap(tester, 'Remove');
    expect(day(), ['plank']);
    await tap(tester, 'Undo');
    expect(day(), ['squat', 'plank']);

    final handle = find.byType(ReorderableDragStartListener).first;
    final finger = await tester.startGesture(tester.getCenter(handle));
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await finger.up();
    await settle(tester);
    expect(day(), ['plank', 'squat']);
  });

  testWidgets('a finger holds the lift where it is', (tester) async {
    await put(tester, const ExerciseScreen('squat'));
    final track = find.byType(Moving);
    expect(find.text('Pause'), findsOneWidget);
    await tester.drag(track, const Offset(120, 0));
    await tester.pump();
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('a muscle or a word finds exercises', (tester) async {
    await put(tester, const LibraryScreen());
    await tester.ensureVisible(find.text('Dumbbells'));
    await settle(tester);
    await tester.tap(find.text('Dumbbells'));
    await settle(tester);
    expect(find.text('Barbell squat'), findsNothing);
    await tester.ensureVisible(find.text('All'));
    await settle(tester);
    await tester.tap(find.text('All'));
    await tester.drag(find.byType(ListView), const Offset(0, 900));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'chest');
    await settle(tester);
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('Barbell squat'), findsNothing);
  });

  testWidgets('a tap changes to another program, and back', (tester) async {
    final provider = await put(tester, const WorkoutTab());
    await tester.runAsync(
      () => provider.addProgram(Program.make(TrainingSplit.full, 3, Kit.gym)),
    );
    await settle(tester);
    await tap(tester, 'Full body');
    await tap(tester, 'Push, pull, legs');
    expect(find.byType(ProgramsScreen), findsNothing);
    expect(provider.program!.split, TrainingSplit.ppl);
    expect(provider.programs, hasLength(2));
    await tap(tester, 'Undo');
    expect(provider.program!.split, TrainingSplit.full);

    await tap(tester, 'Full body');
    await tester.tap(find.bySemanticsLabel('More').last);
    await settle(tester);
    await tap(tester, 'Remove');
    expect(provider.programs, hasLength(1));
    expect(provider.program!.split, TrainingSplit.ppl);
  });

  testWidgets('a past workout can be deleted and brought back', (tester) async {
    final provider = await put(tester, const DoneScreen('old'));
    await tester.tap(find.bySemanticsLabel('Delete workout'));
    await settle(tester);
    expect(provider.workouts, isEmpty);
    await tap(tester, 'Undo');
    expect(provider.setsOf('old'), hasLength(2));
  });

  group('large text on a small phone', () {
    for (final language in ['en', 'ar']) {
      for (final (name, screen) in [
        ('tab', const WorkoutTab()),
        ('day', const DayScreen(DayKind.push)),
        ('program', const NewProgramScreen()),
        ('programs', const ProgramsScreen()),
        ('import', const ImportProgramScreen()),
        ('library', const LibraryScreen(pick: true)),
        ('exercise', const ExerciseScreen('squat')),
        ('done', const DoneScreen('old')),
        ('share', ShareScreen(_old)),
        ('past', const PastWorkoutsScreen()),
      ]) {
        testWidgets('$name $language', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 1.6;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await put(
            tester,
            screen,
            language: language,
            size: const Size(320, 568),
          );
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('live $language', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final provider = await put(
          tester,
          const WorkoutTab(),
          language: language,
          size: const Size(320, 568),
        );
        openWorkout(tester.element(find.byType(WorkoutTab)));
        await settle(tester);
        await settle(tester);
        expect(find.byType(LiveScreen), findsOneWidget);
        provider.setRest(60);
        await settle(tester);
        provider.pause();
        await settle(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
