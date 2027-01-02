import '../figure/lifts.dart';
import '../figure/muscles.dart';
import 'units.dart';

/// What is counted in a set: a bar with its plates, a dumbbell in each hand,
/// one weight held in both, a machine, only repetitions, or seconds.
enum Load {
  bar((5, 300, 2.5, 4, 20), (10, 660, 5, 5, 45)),
  bells((0, 80, 1, 5, 5), (0, 180, 5, 5, 10)),
  one((0, 80, 1, 5, 10), (0, 180, 5, 5, 20)),
  stack((2.5, 400, 2.5, 4, 20), (5, 880, 5, 5, 45)),
  self((1, 60, 1, 5, 10)),
  time((5, 600, 5, 6, 30));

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

  bool get hasWeight => this != self && this != time;
}

enum Equipment { barbell, dumbbells, machine, none }

class Exercise {
  final String ar, en;
  final Load load;
  final Equipment equipment;

  /// What a new one in a program starts with. Rest is in seconds.
  final int sets, reps, rest;

  /// For those the figure cannot show. The others take theirs from the lift.
  final List<Muscle> main, helps;

  /// How to stand, the way out and the way back.
  final List<(String ar, String en)> cues;

  const Exercise(
    this.ar,
    this.en,
    this.load,
    this.equipment,
    this.sets,
    this.reps,
    this.rest, {
    this.main = const [],
    this.helps = const [],
    this.cues = const [],
  });
}

/// The exercises the app knows. The keys are stored with each set, so they
/// must never change.
const exercises = <String, Exercise>{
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
    main: [Muscle.quads, Muscle.glutes],
    helps: [Muscle.abs],
  ),
  'goblet_squat': Exercise(
    'سكوات غوبلت',
    'Goblet squat',
    Load.one,
    Equipment.dumbbells,
    3,
    10,
    90,
    main: [Muscle.quads, Muscle.glutes],
    helps: [Muscle.abs],
  ),
  'split_squat': Exercise(
    'سكوات بلغاري',
    'Bulgarian split squat',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    main: [Muscle.quads, Muscle.glutes],
    helps: [Muscle.hamstrings],
  ),
  'leg_extension': Exercise(
    'رفرفة أمامية للأرجل',
    'Leg extension',
    Load.stack,
    Equipment.machine,
    3,
    12,
    60,
    main: [Muscle.quads],
  ),
  'hip_thrust': Exercise(
    'دفع الورك',
    'Hip thrust',
    Load.bar,
    Equipment.barbell,
    3,
    10,
    120,
    main: [Muscle.glutes],
    helps: [Muscle.hamstrings],
  ),
  'incline_bench': Exercise(
    'بنش مائل',
    'Incline bench press',
    Load.bar,
    Equipment.barbell,
    4,
    8,
    120,
    main: [Muscle.chest, Muscle.frontDelts],
    helps: [Muscle.triceps],
  ),
  'dumbbell_bench': Exercise(
    'بنش بالدمبل',
    'Dumbbell bench press',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    main: [Muscle.chest],
    helps: [Muscle.frontDelts, Muscle.triceps],
  ),
  'chest_press': Exercise(
    'دفع الصدر بالجهاز',
    'Chest press machine',
    Load.stack,
    Equipment.machine,
    3,
    10,
    90,
    main: [Muscle.chest],
    helps: [Muscle.frontDelts, Muscle.triceps],
  ),
  'chest_fly': Exercise(
    'تفتيح الصدر',
    'Chest fly',
    Load.bells,
    Equipment.dumbbells,
    3,
    12,
    60,
    main: [Muscle.chest],
    helps: [Muscle.frontDelts],
  ),
  'dip': Exercise(
    'متوازي',
    'Dip',
    Load.self,
    Equipment.none,
    3,
    8,
    90,
    main: [Muscle.chest, Muscle.triceps],
    helps: [Muscle.frontDelts],
  ),
  'dumbbell_shoulder': Exercise(
    'دفع الكتف بالدمبل',
    'Dumbbell shoulder press',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    main: [Muscle.frontDelts, Muscle.sideDelts],
    helps: [Muscle.triceps],
  ),
  'rear_delt': Exercise(
    'رفرفة خلفية',
    'Rear delt fly',
    Load.bells,
    Equipment.dumbbells,
    3,
    15,
    60,
    main: [Muscle.rearDelts],
    helps: [Muscle.traps],
  ),
  'face_pull': Exercise(
    'سحب للوجه',
    'Face pull',
    Load.stack,
    Equipment.machine,
    3,
    15,
    60,
    main: [Muscle.rearDelts, Muscle.traps],
  ),
  'dumbbell_row': Exercise(
    'تجديف بالدمبل',
    'Dumbbell row',
    Load.bells,
    Equipment.dumbbells,
    3,
    10,
    90,
    main: [Muscle.lats, Muscle.traps],
    helps: [Muscle.biceps, Muscle.rearDelts],
  ),
  'seated_row': Exercise(
    'تجديف جالس',
    'Seated cable row',
    Load.stack,
    Equipment.machine,
    3,
    10,
    90,
    main: [Muscle.lats, Muscle.traps],
    helps: [Muscle.biceps, Muscle.rearDelts],
  ),
  'shrug': Exercise(
    'هز الأكتاف',
    'Shrug',
    Load.bells,
    Equipment.dumbbells,
    3,
    12,
    60,
    main: [Muscle.traps],
    helps: [Muscle.forearms],
  ),
  'barbell_curl': Exercise(
    'بايسبس بالبار',
    'Barbell curl',
    Load.bar,
    Equipment.barbell,
    3,
    10,
    60,
    main: [Muscle.biceps],
    helps: [Muscle.forearms],
  ),
  'hammer_curl': Exercise(
    'بايسبس مطرقة',
    'Hammer curl',
    Load.bells,
    Equipment.dumbbells,
    3,
    12,
    60,
    main: [Muscle.biceps, Muscle.forearms],
  ),
  'skull_crusher': Exercise(
    'ترايسبس مستلقٍ',
    'Skull crusher',
    Load.bar,
    Equipment.barbell,
    3,
    10,
    60,
    main: [Muscle.triceps],
  ),
  'crunch': Exercise(
    'كرنش',
    'Crunch',
    Load.self,
    Equipment.none,
    3,
    15,
    60,
    main: [Muscle.abs],
    helps: [Muscle.obliques],
  ),
  'leg_raise': Exercise(
    'رفع الأرجل',
    'Leg raise',
    Load.self,
    Equipment.none,
    3,
    12,
    60,
    main: [Muscle.abs],
    helps: [Muscle.obliques],
  ),
  'cable_crunch': Exercise(
    'كرنش بالكيبل',
    'Cable crunch',
    Load.stack,
    Equipment.machine,
    3,
    12,
    60,
    main: [Muscle.abs],
    helps: [Muscle.obliques],
  ),
  'back_extension': Exercise(
    'تمديد الظهر',
    'Back extension',
    Load.self,
    Equipment.none,
    3,
    12,
    60,
    main: [Muscle.lowerBack],
    helps: [Muscle.glutes, Muscle.hamstrings],
  ),
  'kettlebell_swing': Exercise(
    'أرجحة الكيتل بل',
    'Kettlebell swing',
    Load.one,
    Equipment.dumbbells,
    3,
    15,
    60,
    main: [Muscle.glutes, Muscle.hamstrings],
    helps: [Muscle.lowerBack],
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

/// How much each muscle works in [key], 1 is the most.
Map<Muscle, double> musclesOf(String key) =>
    lifts[key]?.hit ??
    {
      for (final m in exerciseOf(key).main) m: 1,
      for (final m in exerciseOf(key).helps) m: 0.4,
    };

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
  ]..sort((a, b) => shared(b).compareTo(shared(a)));
  return others.take(5).toList();
}
