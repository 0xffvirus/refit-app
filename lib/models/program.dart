import 'dart:convert';
import 'dart:math';
import '../utils/exercises.dart';
import '../utils/units.dart';
import 'workout.dart';

/// What a day of the week is for. The names are stored. One that came from
/// somebody else can have any name, "Push A", and is called by it.
extension type const DayKind(String name) {
  static const rest = DayKind('rest');
  static const push = DayKind('push');
  static const pull = DayKind('pull');
  static const legs = DayKind('legs');
  static const upper = DayKind('upper');
  static const lower = DayKind('lower');
  static const full = DayKind('full');
  static const chest = DayKind('chest');
  static const arms = DayKind('arms');

  /// Those the app has words for, in this order.
  static const values = [
    rest,
    push,
    pull,
    legs,
    upper,
    lower,
    full,
    chest,
    arms,
  ];

  /// The longest name there can be.
  static const longest = 40;
}

/// How the muscles are divided over the week. The names are stored.
enum TrainingSplit {
  ppl([DayKind.push, DayKind.pull, DayKind.legs], 6),
  upperLower([DayKind.upper, DayKind.lower], 4),
  full([DayKind.full], 3),
  arnold([DayKind.chest, DayKind.arms, DayKind.legs], 6),
  own([], 4);

  /// The days that take turns, and how many a week suit them.
  final List<DayKind> turns;
  final int days;

  const TrainingSplit(this.turns, this.days);

  /// The kinds a day can be changed to.
  List<DayKind> get kinds => [
    DayKind.rest,
    if (this == own) ...[
      DayKind.push,
      DayKind.pull,
      DayKind.legs,
      DayKind.upper,
      DayKind.lower,
      DayKind.full,
    ] else
      ...turns,
  ];
}

/// What there is to train with. The names are stored.
enum Kit { gym, dumbbells, home }

/// One exercise of a day, or of a workout that is going on.
class PlanItem {
  final String exercise;
  final int sets;

  /// Repetitions, or seconds for one that is held.
  final int reps;

  /// Seconds after each set.
  final int rest;

  /// Straight on to the next one without a rest.
  final bool linked;

  const PlanItem({
    required this.exercise,
    required this.sets,
    required this.reps,
    required this.rest,
    this.linked = false,
  });

  factory PlanItem.of(String exercise, {bool linked = false}) {
    final e = exerciseOf(exercise);
    return PlanItem(
      exercise: exercise,
      sets: e.sets,
      reps: e.reps,
      rest: e.rest,
      linked: linked,
    );
  }

  PlanItem copyWith({int? sets, int? reps, int? rest, bool? linked}) =>
      PlanItem(
        exercise: exercise,
        sets: sets ?? this.sets,
        reps: reps ?? this.reps,
        rest: rest ?? this.rest,
        linked: linked ?? this.linked,
      );

  Map<String, Object?> toJson() => {
    'exercise': exercise,
    'sets': sets,
    'reps': reps,
    'rest': rest,
    if (linked) 'linked': true,
  };

  factory PlanItem.fromJson(Map<String, dynamic> json) => PlanItem(
    exercise: json['exercise'] as String,
    sets: json['sets'] as int,
    reps: json['reps'] as int,
    rest: json['rest'] as int,
    linked: json['linked'] as bool? ?? false,
  );

  static String encode(List<PlanItem> items) =>
      jsonEncode([for (final i in items) i.toJson()]);

  static List<PlanItem> decode(String json) => [
    for (final i in jsonDecode(json) as List)
      PlanItem.fromJson(i as Map<String, dynamic>),
  ];

  /// The last one has nothing to go straight on to.
  static List<PlanItem> tidy(List<PlanItem> items) => [
    for (final (i, item) in items.indexed)
      i == items.length - 1 && item.linked
          ? item.copyWith(linked: false)
          : item,
  ];
}

/// A week of training, the same every week.
class Program {
  /// Sorts by when it was added. Empty for the one there was before there
  /// could be several.
  final String id;

  /// Empty when it is called after its split.
  final String name;
  final TrainingSplit split;
  final Kit kit;

  /// Seven, Sunday first.
  final List<DayKind> days;
  final Map<DayKind, List<PlanItem>> lists;

  const Program({
    this.id = '',
    this.name = '',
    required this.split,
    required this.kit,
    required this.days,
    required this.lists,
  });

  /// A week from three answers.
  factory Program.make(TrainingSplit split, int count, Kit kit) => Program(
    split: split,
    kit: kit,
    days: [
      for (var d = 0; d < 7; d++)
        switch (spread[count]!.indexOf(d)) {
          -1 => DayKind.rest,
          _ when split.turns.isEmpty => DayKind.rest,
          final i => split.turns[i % split.turns.length],
        },
    ],
    lists: suggested(kit),
  );

  /// Which days, for a number of them.
  static const spread = <int, List<int>>{
    2: [0, 3],
    3: [0, 2, 4],
    4: [0, 1, 3, 4],
    5: [0, 1, 2, 3, 4],
    6: [0, 1, 2, 3, 4, 5],
  };

  static Map<DayKind, List<PlanItem>> suggested(Kit kit) => {
    for (final MapEntry(key: day, value: keys) in _suggested[kit]!.entries)
      day: [
        for (final key in keys.split(' '))
          PlanItem.of(
            key,
            linked:
                kit == Kit.gym && day == DayKind.push && key == 'lateral_raise',
          ),
      ],
  };

  static const _suggested = <Kit, Map<DayKind, String>>{
    Kit.gym: {
      DayKind.push:
          'bench_press overhead_press incline_dumbbell lateral_raise triceps_pushdown',
      DayKind.pull: 'deadlift lat_pulldown barbell_row dumbbell_curl',
      DayKind.legs: 'squat romanian_deadlift leg_press leg_curl calf_raise',
      DayKind.upper:
          'bench_press barbell_row overhead_press lat_pulldown dumbbell_curl',
      DayKind.lower: 'squat romanian_deadlift leg_curl calf_raise',
      DayKind.full: 'squat bench_press barbell_row lateral_raise plank',
      DayKind.chest: 'bench_press pull_up incline_dumbbell barbell_row',
      DayKind.arms:
          'overhead_press lateral_raise dumbbell_curl triceps_pushdown',
    },
    Kit.dumbbells: {
      DayKind.push: 'incline_dumbbell lateral_raise push_up',
      DayKind.pull: 'dumbbell_row pull_up dumbbell_curl',
      DayKind.legs: 'lunge goblet_squat calf_raise plank',
      DayKind.upper:
          'incline_dumbbell dumbbell_row lateral_raise dumbbell_curl',
      DayKind.lower: 'lunge goblet_squat calf_raise plank',
      DayKind.full: 'lunge incline_dumbbell dumbbell_row dumbbell_curl plank',
      DayKind.chest: 'incline_dumbbell dumbbell_row push_up',
      DayKind.arms: 'lateral_raise dumbbell_curl push_up',
    },
    Kit.home: {
      DayKind.push: 'push_up plank',
      DayKind.pull: 'pull_up plank',
      DayKind.legs: 'lunge calf_raise plank',
      DayKind.upper: 'push_up pull_up plank',
      DayKind.lower: 'lunge calf_raise',
      DayKind.full: 'push_up lunge pull_up calf_raise plank',
      DayKind.chest: 'push_up pull_up',
      DayKind.arms: 'push_up plank',
    },
  };

  DayKind on(DateTime date) => days[date.weekday % 7];
  List<PlanItem> listOf(DayKind kind) => lists[kind] ?? const [];

  /// The kinds a day can be changed to.
  List<DayKind> get kinds => split == TrainingSplit.own
      ? {DayKind.rest, ...lists.keys}.toList()
      : split.kinds;

  Program copyWith({
    String? id,
    String? name,
    List<DayKind>? days,
    Map<DayKind, List<PlanItem>>? lists,
  }) => Program(
    id: id ?? this.id,
    name: name ?? this.name,
    split: split,
    kit: kit,
    days: days ?? this.days,
    lists: lists ?? this.lists,
  );

  Program withList(DayKind kind, List<PlanItem> items) =>
      copyWith(lists: {...lists, kind: PlanItem.tidy(items)});

  Map<String, dynamic> toMap() => {'id': 1, 'data': jsonEncode(toJson())};

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    if (name.isNotEmpty) 'name': name,
    'split': split.name,
    'kit': kit.name,
    'days': [for (final d in days) d.name],
    'lists': {
      for (final MapEntry(:key, :value) in lists.entries)
        key.name: [for (final i in value) i.toJson()],
    },
  };

  factory Program.fromMap(Map<String, dynamic> map) =>
      Program.fromJson(jsonDecode(map['data'] as String));

  factory Program.fromJson(Map<String, dynamic> data) {
    final days = [for (final d in data['days'] as List) DayKind(d as String)];
    if (days.length != 7) throw const FormatException('A week has seven days');
    return Program(
      id: data['id'] as String? ?? '',
      name: data['name'] as String? ?? '',
      split: TrainingSplit.values.byName(data['split'] as String),
      kit: Kit.values.byName(data['kit'] as String),
      days: days,
      lists: {
        for (final MapEntry(:key, :value) in (data['lists'] as Map).entries)
          DayKind(key as String): [
            for (final i in value as List)
              PlanItem.fromJson(i as Map<String, dynamic>),
          ],
      },
    );
  }
}

/// About how long [items] take, to the nearest five minutes.
int minutesFor(List<PlanItem> items) => max(
  5,
  (items.fold(0, (sum, i) => sum + i.sets * (45 + (i.linked ? 0 : i.rest))) /
              300)
          .round() *
      5,
);

/// What to lift after [last], the sets of the time before. The weight most of
/// them had counts, so that warming up and one try at a record don't. When all
/// of them had what [item] asks for, it is a step more; until then the weight
/// stays and the repetitions go up. Under half of them it was too heavy, and a
/// tenth comes off.
({double weight, int reps})? nextLift(PlanItem item, List<WorkoutSet> last) {
  if (last.isEmpty) return null;
  final times = <double, int>{};
  for (final s in last) {
    times[s.weight] = (times[s.weight] ?? 0) + 1;
  }
  final weight = times.entries
      .reduce(
        (a, b) =>
            b.value > a.value || b.value == a.value && b.key > a.key ? b : a,
      )
      .key;
  final reps = [
    for (final s in last)
      if (s.weight == weight) s.reps,
  ];
  final load = exerciseOf(item.exercise).load;
  final held = load.timed;
  final least = reps.reduce(min);
  // Somebody who does fewer sets than planned has to do more in them.
  final reached = least >= item.reps + (reps.length >= item.sets - 1 ? 0 : 2);
  final mean = reps.reduce((a, b) => a + b) ~/ reps.length;
  final more = load == Load.time ? 5 : load.unit;
  if (weight <= 0 || held) {
    return (
      weight: weight,
      reps: reached
          ? min(least + more, held ? load.max.round() * load.unit : 100)
          : max(mean, min(mean + more, item.reps)),
    );
  }
  // A belt for pull-ups takes the same discs as a bar.
  final Load(:step, max: heaviest) = load.hasWeight ? load : Load.bar;
  final shown = massShown(weight);
  if (reached) {
    return (
      weight: shown >= heaviest
          ? weight
          : massStored(min(stepped(shown, step), heaviest)),
      // Nobody who does twelve is sent back to six.
      reps: max(item.reps, least - 2),
    );
  }
  if (reps.reduce(max) * 2 < item.reps) {
    final less = (shown * 0.9 / step).floor() * step;
    return (weight: less > 0 ? massStored(less) : weight, reps: item.reps);
  }
  return (weight: weight, reps: max(mean, min(mean + more, item.reps)));
}

/// Where to go after a set of `items[at]`. In a superset the next exercise
/// comes at once, and the rest after the round. Null when everything is done.
({int at, bool rest})? nextSet(
  List<PlanItem> items,
  int at,
  int Function(PlanItem) done,
) {
  bool open(int i) => done(items[i]) < items[i].sets;
  var first = at, last = at;
  while (first > 0 && items[first - 1].linked) {
    first--;
  }
  while (last < items.length - 1 && items[last].linked) {
    last++;
  }
  for (var i = at + 1; i <= last; i++) {
    if (open(i)) return (at: i, rest: false);
  }
  for (var i = first; i <= last; i++) {
    if (open(i)) return (at: i, rest: true);
  }
  for (var k = 1; k <= items.length; k++) {
    final i = (last + k) % items.length;
    if (open(i)) return (at: i, rest: true);
  }
  return null;
}
