import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/figure/figure.dart';
import 'package:habit_game/figure/lifts.dart';
import 'package:habit_game/figure/muscles.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/screens/workout/workout_bits.dart';
import 'package:habit_game/utils/exercises.dart';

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
    expect(exercises.keys, containsAll(lifts.keys));
    for (final key in exercises.keys) {
      expect(mainMuscles(key), isNotEmpty, reason: key);
      if (lifts.containsKey(key)) {
        expect(exerciseOf(key).cues, hasLength(3), reason: key);
      }
    }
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
