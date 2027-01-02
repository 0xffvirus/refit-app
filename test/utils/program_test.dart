import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/figure/figure.dart';
import 'package:habit_game/figure/lifts.dart';
import 'package:habit_game/figure/muscles.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/models/workout.dart';
import 'package:habit_game/utils/exercises.dart';
import 'package:habit_game/utils/units.dart';

void main() {
  PlanItem item(String key, {int sets = 2, bool linked = false}) =>
      PlanItem(exercise: key, sets: sets, reps: 8, rest: 60, linked: linked);

  test('every answer makes a week with exercises in it', () {
    for (final split in TrainingSplit.values) {
      for (var n = 2; n <= 6; n++) {
        for (final kit in Kit.values) {
          final program = Program.make(split, n, kit);
          final busy = program.days.where((d) => d != DayKind.rest);
          expect(busy, hasLength(split.turns.isEmpty ? 0 : n));
          for (final day in {...busy, ...split.kinds}) {
            if (day == DayKind.rest) continue;
            expect(program.listOf(day), isNotEmpty, reason: '$split $kit $day');
          }
          final again = Program.fromMap(program.toMap());
          expect(again.toMap(), program.toMap());
        }
      }
    }
  });

  test('plans and lifts name exercises the app knows', () {
    for (final list in [for (final k in Kit.values) Program.suggested(k)]) {
      for (final i in list.values.expand((l) => l)) {
        expect(exercises, contains(i.exercise));
      }
    }
  });

  test('every exercise is drawn, explained and named once', () {
    expect(exercises.keys.toSet(), lifts.keys.toSet());
    for (final key in exercises.keys) {
      expect(mainMuscles(key), isNotEmpty, reason: key);
      expect(exerciseOf(key).cues, hasLength(3), reason: key);
    }
    for (final arabic in [true, false]) {
      final names = [
        for (final key in exercises.keys)
          exerciseName(key, arabic: arabic).toLowerCase(),
      ];
      expect(names.toSet(), hasLength(names.length));
    }
  });

  test('words in any order, other names and Arabic find an exercise', () {
    List<String> found(String words) => [
      for (final key in exercises.keys)
        if (isFound(key, words)) key,
    ];
    expect(found('press bench'), contains('bench_press'));
    expect(found('بنش برس'), contains('bench_press'));
    expect(found('rdl'), contains('romanian_deadlift'));
    expect(found('bench swim'), isEmpty);
  });

  test('the AI gets the names that fit the sentence, and not all', () {
    final keys = exercisesFor('3 sets of preacher curls', const ['squat']);
    expect(keys.length, lessThanOrEqualTo(80));
    expect(keys, containsAll(['preacher_curl', 'squat']));
    // The server takes no more than 600 of anything.
    expect(keys.where((k) => exerciseOf(k).load == Load.minutes), isEmpty);
  });

  group('what to lift next', () {
    PlanItem plan(String key, int sets, int reps) =>
        PlanItem(exercise: key, sets: sets, reps: reps, rest: 60);
    List<WorkoutSet> did(String key, List<(double, int)> sets) => [
      for (final (weight, reps) in sets)
        WorkoutSet(
          id: '',
          workoutId: '',
          exercise: key,
          weight: weight,
          reps: reps,
          createdAt: DateTime(2027),
        ),
    ];
    ({double weight, int reps})? next(
      String key,
      List<(double, int)> sets, {
      int of = 3,
      int reps = 8,
    }) => nextLift(plan(key, of, reps), did(key, sets));

    test('a step more once every set is there', () {
      expect(next('bench_press', [(60, 8), (60, 8), (60, 9)]), (
        weight: 62.5,
        reps: 8,
      ));
      // Warming up and a try at a record don't count.
      expect(next('bench_press', [(40, 10), (60, 8), (60, 8), (80, 1)]), (
        weight: 62.5,
        reps: 8,
      ));
      expect(next('bench_press', [(60, 12), (60, 12), (60, 12)]), (
        weight: 62.5,
        reps: 10,
      ));
      expect(next('bench_press', [(300, 8), (300, 8), (300, 8)])!.weight, 300);
    });

    test('the same weight and more repetitions until then', () {
      expect(next('bench_press', [(60, 8), (60, 7), (60, 6)]), (
        weight: 60,
        reps: 8,
      ));
      expect(next('bench_press', [(60, 6), (60, 5), (60, 5)]), (
        weight: 60,
        reps: 6,
      ));
      // One good set of three is not all of them.
      expect(next('bench_press', [(60, 8)]), (weight: 60, reps: 8));
    });

    test('less when it was far too heavy', () {
      expect(next('bench_press', [(100, 3), (100, 2), (100, 2)]), (
        weight: 90,
        reps: 8,
      ));
    });

    test('repetitions and seconds without a weight', () {
      expect(next('push_up', [(0, 12), (0, 12)], of: 2, reps: 12)!.reps, 13);
      expect(next('push_up', [(0, 9), (0, 8)], of: 2, reps: 12)!.reps, 9);
      expect(next('plank', [(0, 45), (0, 45)], of: 2, reps: 45)!.reps, 50);
      expect(next('pull_up', [(5, 8), (5, 8)], of: 2)!.weight, 7.5);
      expect(next('push_up', []), isNull);
      expect(next('running', [(0, 1200)], of: 1, reps: 1200)!.reps, 1260);
    });

    test('lands on discs there are in pounds', () {
      usUnits = true;
      addTearDown(() => usUnits = false);
      final to = next('bench_press', [(60, 8), (60, 8), (60, 8)])!;
      expect(massShown(to.weight) % 2.5, closeTo(0, 0.001));
      expect(to.weight, greaterThan(60));
    });
  });

  test('sets go round a superset before the rest', () {
    final items = [
      item('a', sets: 1),
      item('b', linked: true),
      item('c'),
      item('d', sets: 1),
    ];
    final done = <String, int>{};
    final walk = <String>[];
    var at = 0;
    while (true) {
      final key = items[at].exercise;
      done[key] = (done[key] ?? 0) + 1;
      final next = nextSet(items, at, (i) => done[i.exercise] ?? 0);
      walk.add('$key${next?.rest ?? false ? ' rest' : ''}');
      if (next == null) break;
      at = next.at;
    }
    expect(walk, ['a rest', 'b', 'c rest', 'b', 'c rest', 'd']);
    // One that was passed over is not forgotten.
    expect(nextSet(items, 3, (i) => i.exercise == 'a' ? 0 : 9)?.at, 0);
  });

  test('the last exercise is never linked', () {
    final program = Program.make(
      TrainingSplit.full,
      3,
      Kit.gym,
    ).withList(DayKind.full, [item('squat'), item('plank', linked: true)]);
    expect(program.listOf(DayKind.full).last.linked, isFalse);
  });

  test('every lift can be drawn at every moment', () {
    for (final MapEntry(:key, value: lift) in lifts.entries) {
      for (var t = 0.0; t < 1; t += 0.05) {
        final (at, effort) = lift.moment(t);
        expect(at.isFinite && effort.isFinite, isTrue, reason: '$key at $t');
        expect(lift.cueAt(t), inInclusiveRange(0, 2));
      }
    }
  });

  test('a finger finds the muscle, and the nearest when it just misses', () {
    const size = Size(200, 184);
    final picked = {
      for (var x = 0.0; x < 200; x += 3)
        for (var y = 0.0; y < 184; y += 3)
          ?BodyMap.muscleAt(Offset(x, y), size, BodySide.both),
    };
    expect(picked, Muscle.values.toSet());
    expect(BodyMap.muscleAt(Offset.zero, size, BodySide.both), isNull);
  });

  test('plates for one side', () {
    expect(platesFor(100, 20), [25, 15]);
    expect(platesFor(102.5, 20), [25, 15, 1.25]);
    expect(platesFor(20, 20), isEmpty);
    expect(platesFor(10, 20), isEmpty);
  });
}
