import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var now = DateTime(2027, 1, 1, 18);
  late WorkoutProvider provider;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
  });
  setUp(() async {
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    now = DateTime(2027, 1, 1, 18);
    provider = WorkoutProvider(clock: () => now);
  });
  tearDown(() => DatabaseService.resetForTesting());

  void wait(int minutes) => now = now.add(Duration(minutes: minutes));

  Future<void> lift(String exercise, double weight, int reps) async {
    wait(3);
    await provider.addSet(
      provider.active!,
      exercise: exercise,
      weight: weight,
      reps: reps,
    );
  }

  const squat = PlanItem(exercise: 'squat', sets: 2, reps: 6, rest: 150);

  test('a program and the plan of a workout are kept', () async {
    final program = Program.make(
      TrainingSplit.upperLower,
      4,
      Kit.gym,
    ).withList(DayKind.upper, [squat]);
    await provider.saveProgram(program);
    await provider.start(day: DayKind.upper, items: [squat]);
    final again = WorkoutProvider();
    await again.load();
    expect(again.program!.days, program.days);
    expect(again.program!.listOf(DayKind.upper).single.rest, 150);
    expect(again.active!.day, DayKind.upper);
    expect(again.active!.items.single.exercise, 'squat');
  });

  test('keeps several programs and changes between them', () async {
    Program make(String name) =>
        Program.make(TrainingSplit.full, 3, Kit.gym).copyWith(name: name);
    List<String> names() => [for (final p in provider.programs) p.name];
    // The one from before there could be several.
    await provider.saveProgram(make('old'));
    await provider.addProgram(make('a'));
    final undoAdd = await provider.addProgram(make('b'));
    expect(provider.program!.name, 'b');
    expect(names(), ['old', 'a', 'b']);

    final undo = await provider.useProgram(provider.programs[1]);
    expect(provider.program!.name, 'a');
    expect(names(), ['old', 'a', 'b'], reason: 'none changes its place');
    await provider.saveProgram(provider.programs.last.copyWith(name: 'B'));
    expect(provider.program!.name, 'a', reason: 'only the name changed');
    expect(names(), ['old', 'a', 'B']);

    final again = WorkoutProvider();
    await again.load();
    expect(again.program!.name, 'a');
    expect([for (final p in again.programs) p.name], ['old', 'a', 'B']);

    final back = await provider.removeProgram(provider.program!);
    expect(provider.program!.name, 'old');
    expect(names(), ['old', 'B']);
    await back();
    expect(provider.program!.name, 'a');
    await undo();
    expect(provider.program!.name, 'b');
    await undoAdd();
    expect(names(), ['old', 'a']);
    for (final _ in [1, 2]) {
      await provider.removeProgram(provider.programs.last);
    }
    await again.load();
    expect(again.program, isNull);
    expect(again.programs, isEmpty);
  });

  test('offers last time set by set, until today goes another way', () async {
    await provider.start(items: [squat]);
    expect(provider.offer(provider.active!, squat), (weight: 20.0, reps: 6));
    await lift('squat', 100, 6);
    // Nothing from before, so what was just lifted.
    expect(provider.offer(provider.active!, squat), (weight: 100.0, reps: 6));
    await lift('squat', 95, 5);
    await provider.finish(provider.active!);

    wait(60 * 48);
    await provider.start(items: [squat]);
    expect(provider.offer(provider.active!, squat), (weight: 100.0, reps: 6));
    await lift('squat', 100, 6);
    expect(provider.offer(provider.active!, squat), (weight: 95.0, reps: 5));
    await lift('squat', 102.5, 6);
    expect(provider.offer(provider.active!, squat), (weight: 102.5, reps: 5));
  });

  test('records without weight count repetitions', () async {
    await provider.start();
    await lift('pull_up', 0, 8);
    expect(provider.wouldBeat('pull_up', 0, 8), isFalse);
    expect(provider.wouldBeat('pull_up', 0, 9), isTrue);
    // The first with weight is a starting point of its own.
    expect(provider.wouldBeat('pull_up', 10, 5), isFalse);
  });

  test('a pause does not count, and holds the rest', () async {
    await provider.start(items: [squat]);
    wait(10);
    provider.setRest(120);
    provider.pause();
    wait(30);
    expect(provider.minutesOf(provider.active!), 10);
    expect(provider.restLeft, const Duration(seconds: 120));
    await provider.resume();
    expect(provider.minutesOf(provider.active!), 10);
    expect(provider.restLeft, const Duration(seconds: 120));
    provider.addRest(-15);
    expect(provider.restLeft, const Duration(seconds: 105));
    provider.addRest(-120);
    expect(provider.rest, isNull);
  });

  test('a forgotten workout ends with its last set', () async {
    final workout = await provider.start(items: [squat]);
    await lift('squat', 60, 6);
    wait(600);
    await provider.finish(workout);
    expect(provider.minutesOf(provider.workouts.single), 3);
    await provider.reopen(workout);
    expect(provider.active, isNotNull);
  });

  test('a deleted workout comes back with its sets', () async {
    final workout = await provider.start(items: [squat]);
    await lift('squat', 60, 6);
    final sets = provider.setsOf(workout.id);
    await provider.delete(workout.id);
    expect(provider.workouts, isEmpty);
    await provider.restore(workout, sets);
    expect(provider.setsOf(workout.id).single.weight, 60);
  });

  test('both dumbbells count', () async {
    final workout = await provider.start();
    await lift('dumbbell_curl', 10, 10);
    await lift('squat', 50, 2);
    expect(provider.volumeOf(workout.id), 300);
  });
}
