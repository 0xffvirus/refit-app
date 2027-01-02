import '../figure/lifts.dart';
import '../figure/muscles.dart';
import 'dishes.dart' show normalizeArabic;
import 'units.dart';

part 'exercise_cues.dart';
part 'exercises_more.dart';

/// What is counted in a set: a bar with its plates, a dumbbell in each hand,
/// one weight held in both, a machine, only repetitions, seconds, or minutes.
enum Load {
  bar((5, 300, 2.5, 4, 20), (10, 660, 5, 5, 45)),
  bells((0, 80, 1, 5, 5), (0, 180, 5, 5, 10)),
  one((0, 80, 1, 5, 10), (0, 180, 5, 5, 20)),
  stack((2.5, 400, 2.5, 4, 20), (5, 880, 5, 5, 45)),
  self((1, 60, 1, 5, 10)),
  time((5, 600, 5, 6, 30)),
  minutes((1, 120, 1, 5, 20));

  final (double, double, double, int, double) _kilos;
  final (double, double, double, int, double)? _pounds;

  const Load(this._kilos, [this._pounds]);

  (double, double, double, int, double) get _scale =>
      usUnits ? _pounds ?? _kilos : _kilos;

  /// The ruler: from, to, step, and how many steps lie between two labels.
  /// Weights are as they are shown, in kilos or in pounds.
  double get min => _scale.$1;
  double get max => _scale.$2;
  double get step => _scale.$3;
  int get every => _scale.$4;

  /// Where a first set starts.
  double get first => _scale.$5;

  bool get hasWeight => this != self && !timed;

  /// Its repetitions are seconds.
  bool get timed => this == time || this == minutes;

  /// How many of what is stored one on the ruler is.
  int get unit => this == minutes ? 60 : 1;
}

enum Equipment { barbell, dumbbells, machine, none, kettlebell, bands, other }

class Exercise {
  final String ar, en;
  final (Load, Equipment) _kind;

  /// What a new one in a program starts with. Rest is in seconds.
  final int sets, reps, rest;

  /// How to stand, the way out and the way back.
  final List<(String ar, String en)> cues;

  /// Other names people look for.
  final List<String> aka;

  const Exercise(
    this.ar,
    this.en,
    Load load,
    Equipment equipment,
    this.sets,
    this.reps,
    this.rest, {
    this.cues = const [],
    this.aka = const [],
  }) : _kind = (load, equipment);

  const Exercise._(
    this._kind,
    this.ar,
    this.en,
    this.cues, {
    this.sets = 3,
    this.reps = 10,
    this.rest = 90,
    this.aka = const [],
  });

  Load get load => _kind.$1;
  Equipment get equipment => _kind.$2;
}

const _bar = (Load.bar, Equipment.barbell);
const _plates = (Load.stack, Equipment.barbell);
const _bells = (Load.bells, Equipment.dumbbells);
const _bell = (Load.one, Equipment.dumbbells);
const _kettle = (Load.one, Equipment.kettlebell);
const _kettles = (Load.bells, Equipment.kettlebell);
const _stack = (Load.stack, Equipment.machine);
const _weight = (Load.one, Equipment.other);
const _band = (Load.self, Equipment.bands);
const _body = (Load.self, Equipment.none);
const _free = (Load.self, Equipment.other);
const _hold = (Load.time, Equipment.none);
const _move = (Load.time, Equipment.other);

/// A machine that helps: its plates are not what is lifted.
const _gym = (Load.self, Equipment.machine);

// For the heart: anywhere, or on a machine.
const _cardio = (Load.minutes, Equipment.none);
const _machine = (Load.minutes, Equipment.machine);

/// The exercises the app knows, the ones most people do first. The keys are
/// stored with each set, so they must never change.
const exercises = <String, Exercise>{..._popular, ..._more};

const _popular = <String, Exercise>{
  'squat': Exercise(
    'سكوات بالبار',
    'Barbell squat',
    Load.bar,
    Equipment.barbell,
    4,
    6,
    150,
    cues: [
      ('البار فوق منتصف القدم', 'Bar over the middle of your feet'),
      ('الورك والركبة ينثنيان معًا', 'Hips and knees bend together'),
      ('انزل حتى يستوي الفخذ ثم ادفع', 'Thighs level or lower, then drive up'),
    ],
    aka: ['back squat'],
  ),
  'bench_press': Exercise(
    'بنش برس',
    'Bench press',
    Load.bar,
    Equipment.barbell,
    4,
    8,
    120,
    cues: [
      (
        'القدمان ثابتتان ولوحا الكتف للخلف',
        'Feet flat, shoulder blades pulled back',
      ),
      ('أنزل البار إلى أسفل الصدر', 'Lower to the lower chest'),
      ('ادفع والساعد عمودي', 'Press up, forearms upright'),
    ],
    aka: ['barbell', 'بار'],
  ),
  'deadlift': Exercise(
    'ديدلفت',
    'Deadlift',
    Load.bar,
    Equipment.barbell,
    3,
    5,
    180,
    cues: [
      (
        'البار ملاصق للساق والذراعان ممدودتان',
        'Bar against your shins, arms straight',
      ),
      ('ظهرك مستقيم وادفع الأرض', 'Flat back, push the floor away'),
      ('أنزله قريبًا من ساقيك', 'Lower it close to your legs'),
    ],
    aka: ['conventional', 'barbell'],
  ),
  'overhead_press': Exercise(
    'دفع الكتف',
    'Overhead press',
    Load.bar,
    Equipment.barbell,
    3,
    8,
    120,
    cues: [
      (
        'ابدأ من أعلى الصدر والكوع تحت البار',
        'Start at the collarbones, elbows under the bar',
      ),
      (
        'ادفع حتى يصير البار فوق منتصف القدم',
        'Press until the bar is over your feet',
      ),
      ('أرجعه ولا تقوّس ظهرك', 'Ribs down as it comes back'),
    ],
    aka: ['ohp', 'military press', 'shoulder press'],
  ),
  'barbell_row': Exercise(
    'تجديف بالبار',
    'Barbell row',
    Load.bar,
    Equipment.barbell,
    3,
    8,
    90,
    cues: [
      ('مِل للأمام وظهرك مستقيم', 'Lean forward and keep your back flat'),
      (
        'اسحب إلى أعلى البطن وابدأ من الكوع',
        'Pull to your upper belly, elbows first',
      ),
      ('أنزله حتى تمتد ذراعاك', 'Let it down until your arms are straight'),
    ],
    aka: ['bent over row'],
  ),
  'pull_up': Exercise(
    'عقلة',
    'Pull-up',
    Load.self,
    Equipment.none,
    3,
    8,
    120,
    cues: [
      ('ابدأ من تعلّق كامل', 'Start from a full hang'),
      (
        'ادفع الكوعين للأسفل حتى يعلو ذقنك البار',
        'Drive the elbows down, chin over the bar',
      ),
      ('انزل ببطء دون تأرجح', 'Come down slowly, no swinging'),
    ],
    aka: ['pullup'],
  ),
  'lat_pulldown': Exercise(
    'سحب علوي',
    'Lat pulldown',
    Load.stack,
    Equipment.machine,
    3,
    10,
    90,
    cues: [
      ('ثبّت الفخذين تحت المسند', 'Thighs firm under the pads'),
      ('اسحب إلى أعلى الصدر', 'Pull to the top of your chest'),
      ('أرجعه ببطء', 'Let it rise slowly'),
    ],
    aka: ['cable'],
  ),
  'lateral_raise': Exercise(
    'رفرفة جانبية',
    'Lateral raise',
    Load.bells,
    Equipment.dumbbells,
    3,
    15,
    60,
    cues: [
      ('ثنية خفيفة في الكوع', 'Elbows slightly bent'),
      ('ارفع إلى مستوى الكتف فقط', 'Lift to shoulder height, no higher'),
      ('أنزل أبطأ مما ترفع', 'Lower slower than you lift'),
    ],
    aka: ['side raise', 'dumbbell'],
  ),
  'dumbbell_curl': Exercise(
    'بايسبس بالدمبل',
    'Dumbbell curl',
    Load.bells,
    Equipment.dumbbells,
    3,
    12,
    60,
    cues: [
      ('ثبّت الكوعين بجانب الجسم', 'Keep the elbows by your sides'),
      ('لفّ الكف للأعلى أثناء الرفع', 'Turn the palms up as you lift'),
      ('أنزل حتى تمتد الذراع', 'Lower all the way'),
    ],
    aka: ['biceps curl'],
  ),
  'triceps_pushdown': Exercise(
    'ترايسبس بالكيبل',
    'Triceps pushdown',
    Load.stack,
    Equipment.machine,
    3,
    12,
    60,
    cues: [
      ('الكوع ثابت في مكانه', 'Elbows stay still'),
      ('ادفع حتى تمتد الذراع', 'Press until the arms are straight'),
      ('ارجع ببطء نحو الصدر', 'Come back slowly to the chest'),
    ],
    aka: ['cable'],
  ),
  'romanian_deadlift': Exercise(
    'ديدلفت روماني',
    'Romanian deadlift',
    Load.bar,
    Equipment.barbell,
    3,
    8,
    120,
    cues: [
      (
        'ثنية خفيفة في الركبة والبار قريب من الساق',
        'Knees soft, bar close to your legs',
      ),
      ('ادفع الورك للخلف', 'Push your hips back'),
      ('قف عند شد خلفية الفخذ', 'Stand when the back of the thighs is tight'),
    ],
    aka: ['rdl', 'barbell'],
  ),
  'leg_press': Exercise(
    'دفع الأرجل',
    'Leg press',
    Load.stack,
    Equipment.machine,
    3,
    10,
    90,
    cues: [
      ('أسفل الظهر ملاصق للمسند', 'Lower back stays on the pad'),
      ('الركبة في اتجاه أصابع القدم', 'Knees follow your toes'),
      (
        'ادفع ولا تقفل الركبة في الأعلى',
        'Push back, but do not lock the knees',
      ),
    ],
  ),
  'lunge': Exercise(
    'الطعن',
    'Lunge',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    cues: [
      ('قف مستقيمًا والوزن بجانبك', 'Stand tall, weights by your sides'),
      (
        'خطوة واسعة والركبة الخلفية قريبة من الأرض',
        'A long step, back knee just above the floor',
      ),
      ('ادفع بكعب القدم الأمامية', 'Push back through the front heel'),
    ],
  ),
  'leg_curl': Exercise(
    'ثني الأرجل',
    'Leg curl',
    Load.stack,
    Equipment.machine,
    3,
    12,
    60,
    cues: [
      ('المسند فوق الكعب مباشرة', 'Pad just above the heels'),
      ('الورك ثابت على المقعد', 'Hips stay on the bench'),
      ('ثانيتان إلى ثلاث في النزول', 'Two to three seconds on the way down'),
    ],
    aka: ['hamstring curl'],
  ),
  'calf_raise': Exercise(
    'رفع السمانة',
    'Calf raise',
    Load.bells,
    Equipment.dumbbells,
    4,
    15,
    60,
    cues: [
      ('أنزل الكعب تحت مستوى الدرجة', 'Let the heels drop below the step'),
      (
        'ارتفع لأعلى ما تستطيع ثم توقف لحظة',
        'Rise as high as you can, then pause',
      ),
      ('انزل ببطء', 'Come down slowly'),
    ],
    aka: ['dumbbell'],
  ),
  'push_up': Exercise(
    'ضغط',
    'Push-up',
    Load.self,
    Equipment.none,
    3,
    15,
    60,
    cues: [
      (
        'اليدان أوسع قليلًا من الكتف',
        'Hands a little wider than the shoulders',
      ),
      (
        'انزل كقطعة واحدة والصدر قريب من الأرض',
        'Down as one piece, chest close to the floor',
      ),
      ('ادفع والورك في خط واحد', 'Push up, hips in line'),
    ],
    aka: ['pushup', 'press up'],
  ),
  'incline_dumbbell': Exercise(
    'بنش علوي بالدمبل',
    'Incline dumbbell press',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    cues: [
      ('ميل المقعد نحو 30 درجة', 'Bench at about 30 degrees'),
      ('أنزل الدمبل بجانب أعلى الصدر', 'Lower beside the upper chest'),
      ('ادفع للأعلى لا للأمام', 'Press up, not forward'),
    ],
  ),
  'plank': Exercise(
    'بلانك',
    'Plank',
    Load.time,
    Equipment.none,
    3,
    60,
    60,
    cues: [
      ('الكوع تحت الكتف', 'Elbows under the shoulders'),
      (
        'خط مستقيم من الرأس إلى الكعب، وتنفّس',
        'One straight line from head to heels, and breathe',
      ),
      ('انزل بلطف', 'Come down gently'),
    ],
  ),
  'front_squat': Exercise(
    'سكوات أمامي',
    'Front squat',
    Load.bar,
    Equipment.barbell,
    4,
    6,
    150,
    cues: _frontSquat,
  ),
  'goblet_squat': Exercise(
    'سكوات غوبلت',
    'Goblet squat',
    Load.one,
    Equipment.dumbbells,
    3,
    10,
    90,
    cues: _gobletSquat,
  ),
  'split_squat': Exercise(
    'سكوات بلغاري',
    'Bulgarian split squat',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    cues: _splitSquat,
    aka: ['bss'],
  ),
  'leg_extension': Exercise(
    'رفرفة أمامية للأرجل',
    'Leg extension',
    Load.stack,
    Equipment.machine,
    3,
    12,
    60,
    cues: _legExtension,
    aka: ['quad extension'],
  ),
  'hip_thrust': Exercise(
    'دفع الورك',
    'Hip thrust',
    Load.bar,
    Equipment.barbell,
    3,
    10,
    120,
    cues: _hipThrust,
    aka: ['barbell'],
  ),
  'incline_bench': Exercise(
    'بنش مائل',
    'Incline bench press',
    Load.bar,
    Equipment.barbell,
    4,
    8,
    120,
    cues: _benchIncline,
    aka: ['barbell'],
  ),
  'dumbbell_bench': Exercise(
    'بنش بالدمبل',
    'Dumbbell bench press',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    cues: _benchBells,
  ),
  'chest_press': Exercise(
    'دفع الصدر بالجهاز',
    'Chest press machine',
    Load.stack,
    Equipment.machine,
    3,
    10,
    90,
    cues: _chestMachine,
  ),
  'chest_fly': Exercise(
    'تفتيح الصدر',
    'Chest fly',
    Load.bells,
    Equipment.dumbbells,
    3,
    12,
    60,
    cues: _flyBells,
    aka: ['dumbbell fly', 'flye'],
  ),
  'dip': Exercise(
    'متوازي',
    'Dip',
    Load.self,
    Equipment.none,
    3,
    8,
    90,
    cues: _dipChest,
    aka: ['dips'],
  ),
  'dumbbell_shoulder': Exercise(
    'دفع الكتف بالدمبل',
    'Dumbbell shoulder press',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    cues: _shoulderBells,
  ),
  'rear_delt': Exercise(
    'رفرفة خلفية',
    'Rear delt fly',
    Load.bells,
    Equipment.dumbbells,
    3,
    15,
    60,
    cues: _rearFly,
    aka: ['reverse fly'],
  ),
  'face_pull': Exercise(
    'سحب للوجه',
    'Face pull',
    Load.stack,
    Equipment.machine,
    3,
    15,
    60,
    cues: _facePull,
    aka: ['cable'],
  ),
  'dumbbell_row': Exercise(
    'تجديف بالدمبل',
    'Dumbbell row',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    cues: _rowOne,
  ),
  'seated_row': Exercise(
    'تجديف جالس',
    'Seated cable row',
    Load.stack,
    Equipment.machine,
    3,
    10,
    90,
    cues: _rowSeated,
    aka: ['cable row'],
  ),
  'shrug': Exercise(
    'هز الأكتاف',
    'Shrug',
    Load.bells,
    Equipment.dumbbells,
    3,
    12,
    60,
    cues: _shrug,
  ),
  'barbell_curl': Exercise(
    'بايسبس بالبار',
    'Barbell curl',
    Load.bar,
    Equipment.barbell,
    3,
    10,
    60,
    cues: _curl,
  ),
  'hammer_curl': Exercise(
    'بايسبس مطرقة',
    'Hammer curl',
    Load.bells,
    Equipment.dumbbells,
    3,
    12,
    60,
    cues: _hammerCurl,
  ),
  'skull_crusher': Exercise(
    'ترايسبس مستلقٍ',
    'Skull crusher',
    Load.bar,
    Equipment.barbell,
    3,
    10,
    60,
    cues: _skullCrusher,
  ),
  'crunch': Exercise(
    'كرنش',
    'Crunch',
    Load.self,
    Equipment.none,
    3,
    15,
    60,
    cues: _crunch,
  ),
  'leg_raise': Exercise(
    'رفع الأرجل',
    'Leg raise',
    Load.self,
    Equipment.none,
    3,
    12,
    60,
    cues: _legRaise,
  ),
  'cable_crunch': Exercise(
    'كرنش بالكيبل',
    'Cable crunch',
    Load.stack,
    Equipment.machine,
    3,
    12,
    60,
    cues: _crunchCable,
  ),
  'back_extension': Exercise(
    'تمديد الظهر',
    'Back extension',
    Load.self,
    Equipment.none,
    3,
    12,
    60,
    cues: _backExtension,
  ),
  'kettlebell_swing': Exercise(
    'أرجحة الكيتل بل',
    'Kettlebell swing',
    Load.one,
    Equipment.kettlebell,
    3,
    15,
    60,
    cues: _swing,
  ),
};

/// What is known about [key]. One people typed the name of is counted like a
/// machine, which asks for a weight and nothing else.
Exercise exerciseOf(String key) =>
    exercises[key] ??
    Exercise(key, key, Load.stack, Equipment.machine, 3, 10, 90);

/// The name of a built-in exercise, or [key] itself for one people typed.
String exerciseName(String key, {required bool arabic}) =>
    arabic ? exerciseOf(key).ar : exerciseOf(key).en;

/// All its names, ready to be searched.
String _names(String key) {
  final e = exerciseOf(key);
  return normalizeArabic([e.ar, e.en, ...e.aka].join(' '));
}

/// Whether every word of [query] is in a name of [key] or in [more].
bool isFound(String key, String query, [String more = '']) {
  final text = '${_names(key)} ${normalizeArabic(more)}';
  return normalizeArabic(query).split(' ').every(text.contains);
}

/// The exercises [sentence] may be about, for an AI that only takes [most]:
/// the newest of this person, those with a word in common, then those most
/// people do. Without the long ones: a spoken set ends at ten minutes.
List<String> exercisesFor(
  String sentence,
  Iterable<String> recent, {
  int most = 80,
}) {
  final words = normalizeArabic(
    sentence,
  ).split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)).where((w) => w.length > 2);
  int shared(String key) => _names(key)
      .split(' ')
      .where((n) => n.length > 2)
      .where((n) => words.any((w) => w.contains(n) || n.contains(w)))
      .length;
  final close = {
    for (final key in exercises.keys)
      if (shared(key) case final n when n > 0) key: n,
  };
  final order = [...close.keys];
  final near = [...order]
    ..sort((a, b) {
      final by = close[b]!.compareTo(close[a]!);
      return by != 0 ? by : order.indexOf(a) - order.indexOf(b);
    });
  return {
    ...recent.take(20),
    ...near,
    ...exercises.keys,
  }.where((k) => exerciseOf(k).load != Load.minutes).take(most).toList();
}

/// How much each muscle works in [key], 1 is the most.
Map<Muscle, double> musclesOf(String key) => lifts[key]?.hit ?? const {};

List<Muscle> mainMuscles(String key) => [
  for (final MapEntry(key: m, :value) in musclesOf(key).entries)
    if (value >= 0.75) m,
];

List<Muscle> helpingMuscles(String key) => [
  for (final MapEntry(key: m, :value) in musclesOf(key).entries)
    if (value < 0.75) m,
];

/// Up to five others for the same muscles, the closest first.
List<String> similarTo(String key) {
  final main = mainMuscles(key).toSet(), all = musclesOf(key).keys.toSet();
  int shared(String other) => mainMuscles(other).where(main.contains).length;
  final others = [
    for (final other in exercises.keys)
      if (other != key && mainMuscles(other).any(all.contains)) other,
  ];
  // The fewest other muscles first, then the order of the list.
  final order = {
    for (final (i, other) in others.indexed)
      other: (shared(other), mainMuscles(other).length, i),
  };
  others.sort((a, b) {
    final (x, y) = (order[a]!, order[b]!);
    return x.$1 != y.$1
        ? y.$1.compareTo(x.$1)
        : x.$2 != y.$2
        ? x.$2.compareTo(y.$2)
        : x.$3.compareTo(y.$3);
  });
  return others.take(5).toList();
}
