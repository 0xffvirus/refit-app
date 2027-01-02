import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/utils/exercise_names.dart';
import 'package:habit_game/utils/exercises.dart';
import 'package:habit_game/utils/program_import.dart';

const _hevy =
    '"title","start_time","end_time","description","exercise_title",'
    '"superset_id","exercise_notes","set_index","set_type","weight_kg","reps",'
    '"distance_km","duration_seconds","rpe"\n';
String _set(
  String title,
  String start,
  String exercise,
  int? reps, {
  String type = 'normal',
  String together = '',
  int? seconds,
}) =>
    '"$title","$start","$start","Felt ""good"",\nreally","$exercise",'
    '"$together","",0,"$type",60,${reps ?? ''},,${seconds ?? ''},\n';

void main() {
  test('finds exercises by the names of other apps', () {
    for (final (name, key) in const [
      ('Bench Press (Barbell)', 'bench_press'),
      ('Bench Press (Dumbbell)', 'dumbbell_bench'),
      ('Incline Bench Press (Dumbbell)', 'incline_dumbbell'),
      ('Romanian Deadlift (Barbell)', 'romanian_deadlift'),
      ('Seated Overhead Press (Dumbbell)', 'dumbbell_shoulder'),
      ('Triceps Rope Pushdown', 'triceps_rope_pushdown'),
      ('Iso-Lateral Row (Machine)', 'iso_lateral_row'),
      ('Cable Twist (Down to up)', 'cable_twist_up'),
      ('Lever Narrow Grip Seated Row', 'machine_row'),
      ('Lever Seated Leg Curl', 'seated_leg_curl'),
      ('Barbell Full Squat', 'squat'),
      ('Dumbbell One Arm Bent-over Row', 'bent_over_dumbbell_row'),
      ('squat', 'squat'),
    ]) {
      expect(exerciseNamed(name), key, reason: name);
    }
    // Better none than a wrong one.
    for (final name in ['Yoga', 'Kettlebell Halo', 'Warm Up', '', 'تمرين']) {
      expect(exerciseNamed(name), isNull, reason: name);
    }
    for (final MapEntry(:key, :value) in exercises.entries) {
      expect(exerciseNamed(value.en), key);
    }
  });

  test('makes a week out of what Hevy exported', () {
    final program = programOfWorkouts(
      '$_hevy'
      // Monday, and a shorter week after it.
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 12, type: 'warmup')}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 8)}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 8)}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 6)}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Overhead Press (Barbell)', 10, together: '0')}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Lateral Raise (Dumbbell)', 15, together: '0')}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Plank', null, seconds: 45)}'
      '${_set('Leg day A', '16 Dec 2026, 18:02', 'Squat (Barbell)', 5)}'
      '${_set('Leg day A', '16 Dec 2026, 18:02', 'Kettlebell Halo', 5)}'
      '${_set('Push', '21 Dec 2026, 18:02', 'Bench Press (Barbell)', 9)}'
      '${_set('Old', '1 Jan 2026, 18:02', 'Plank', null, seconds: 45)}',
    )!;
    expect(program.name, 'Hevy');
    const legs = DayKind('Leg day A');
    expect(program.days, [
      DayKind.rest,
      DayKind.push,
      DayKind.rest,
      legs,
      DayKind.rest,
      DayKind.rest,
      DayKind.rest,
    ]);
    expect(program.kinds, [DayKind.rest, DayKind.push, legs]);
    // As it was done last.
    expect(program.listOf(DayKind.push).single.reps, 9);
    expect(
      [for (final i in program.listOf(legs)) i.exercise],
      // What isn't known keeps its name.
      ['squat', 'Kettlebell Halo'],
    );
    expect(Program.fromMap(program.toMap()).days, program.days);
  });

  test('reads sets, times and supersets', () {
    final items = programOfWorkouts(
      '$_hevy'
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 12, type: 'warmup')}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 8)}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 8)}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Bench Press (Barbell)', 6)}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Overhead Press (Barbell)', 10, together: '0')}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Lateral Raise (Dumbbell)', 15, together: '0')}'
      '${_set('Push', '14 Dec 2026, 18:02', 'Plank', null, seconds: 45)}',
    )!.listOf(DayKind.push);
    expect(
      [for (final i in items) (i.exercise, i.sets, i.reps, i.linked)],
      [
        ('bench_press', 3, 8, false),
        ('overhead_press', 1, 10, true),
        ('lateral_raise', 1, 15, false),
        ('plank', 1, 45, false),
      ],
    );
  });

  test('reads Lyfta, and workouts that share a name', () {
    const head =
        '\uFEFF Title,Date,Duration,Exercise,"Superset id",Weight,Reps,'
        'Distance,Time,"Set Type"\r\n';
    String set(String date, String exercise, String reps, String time) =>
        '"Workout","$date 08:00:00",01:05:30,"$exercise",null,20.000,$reps,'
        'null,$time,NORMAL_SET\r\n';
    final program = programOfWorkouts(
      '$head'
      '${set('2026-12-20', 'Barbell Bench Press', '8', 'null')}'
      '${set('2026-12-22', 'Barbell Full Squat', '5', 'null')}'
      '${set('2026-12-22', 'Plank', '', '1:15')}',
    )!;
    expect(program.name, 'Lyfta');
    expect(program.listOf(program.days[0]).single.exercise, 'bench_press');
    expect(program.listOf(program.days[2]).last.reps, 75);
    expect(program.days[0], isNot(program.days[2]));
  });

  test('says no to another file', () {
    for (final text in ['', 'hello', 'a,b\n1,2', '{"x": 1}', _hevy, '"']) {
      expect(programOfWorkouts(text), isNull, reason: text);
    }
  });

  test('spreads days that have no weekday', () {
    BroughtDay day(String title, [int? weekday]) =>
        (title: title, weekday: weekday, items: [PlanItem.of('squat')]);
    final program = programOfDays('Mine', [
      day('سحب'),
      day('Legs'),
      day('Legs'),
    ]);
    expect(program.days, [
      DayKind.pull,
      DayKind.rest,
      DayKind.legs,
      DayKind.rest,
      const DayKind('Legs 2'),
      DayKind.rest,
      DayKind.rest,
    ]);
    expect(programOfDays('', [day('A', 6)]).days.last.name, 'A');
    expect(
      programOfDays('', [for (var i = 0; i < 20; i++) day('D$i')]).lists.length,
      12,
    );
  });
}
