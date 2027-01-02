import '../models/habit.dart';
import 'world.dart';

/// The colours a habit can have. The keys are stored in the database, so they
/// must never change; 2 was a green that now belongs to what is done.
const habitWorlds = <int, World>{
  3: World.calm,
  4: World.food,
  5: World.move,
  1: World.water,
  6: World.wine,
};

World habitWorld(Habit habit) =>
    habitWorlds[habit.color] ??
    switch (habitArt(habit.icon, habit.name)) {
      'bookOpen' || 'book' || 'stand' || 'mosque' || 'lantern' => World.calm,
      'shoes' || 'bed' || 'moon' => World.wine,
      'dumbbell' || 'bicycle' || 'pills' || 'phone' => World.move,
      'glass' || 'sun' || 'plant' || 'toothbrush' || 'clipboard' => World.water,
      _ => World.food,
    };

/// Pictures to choose from. Stored by name, like the older keys in [habitArt].
const habitPictures = [
  'bookOpen', 'shoes', 'dumbbell', 'bicycle', 'sun', 'moon', 'bed', 'pad', //
  'pen', 'pills', 'toothbrush', 'plant', 'coinjar', 'phone', 'letter', 'pot',
  'cup', 'laban', 'dates', 'camera', 'key', 'clipboard',
];
const prayerPictures = ['stand', 'mat', 'lantern', 'mosque'];

/// Only words that hardly mean anything else: not الظهر, which is also a back.
final _prayer = RegExp(
  r'قر[آا]ن|(^|\s|ال)صل(ا|و)|صلّ|[أاي]صلي|تراويح|ذكار|تهج|قيام الليل|الفجر|'
  r'(^|\s)(ال)?(وتر|ضحى|ورد)(\s|$)|سورة|سور |الكهف|تسبيح|استغفار|مسجد|'
  r'qur.?an|koran|\bpray|\bsala[ht]|\bnamaz|tara[wv]ee?h|tahajj|\bfajr|\bwitr|'
  r'\bd?h?uha\b|\bzuhr|\bdhuhr|\bmaghrib|\bisha\b|dhikr|zikr|a[tdz]h?kar|'
  r'\bsurah?\b|\bkahf|tasbee?h|istighfar|mosque|masjid',
  caseSensitive: false,
);

/// Quran and prayer have their own places, and the pet stays away from them.
bool isPrayer(String icon, String name) =>
    icon == 'quran' || prayerPictures.contains(icon) || _prayer.hasMatch(name);

/// The drawn object of a habit. The keys are stored in the database, so they
/// must never change.
String habitArt(String icon, String name) => switch (icon) {
  _ when prayerPictures.contains(icon) => icon,
  _ when isPrayer(icon, name) => 'stand',
  'gym' => 'dumbbell',
  'walk' || 'run' => 'shoes',
  'bike' => 'bicycle',
  'book' => 'bookOpen',
  'study' => 'book',
  'write' => 'pad',
  'sleep' => 'bed',
  'stretch' => 'sun',
  'water' || 'swim' => 'glass',
  'food' => 'kabsa',
  'nosugar' => 'cup',
  'pill' => 'pills',
  'money' => 'coinjar',
  'call' => 'phone',
  'family' => 'letter',
  'home' => 'key',
  'code' || 'check' || '' => 'clipboard',
  _ when habitPictures.contains(icon) => icon,
  _ => 'plant',
};

/// A habit that is ready to start, named by `AppLocalizations.presetName`.
typedef HabitPreset = ({
  String icon,
  int color,
  int target,
  String unit,
  int weekdays,

  /// Where the sun starts when the time is asked, in minutes after midnight.
  int around,
});

const _sunTueThu = 1 << 0 | 1 << 2 | 1 << 4;

/// The first seven are shown, and the others wait behind "Something else".
const List<HabitPreset> habitPresets = [
  (
    icon: 'book',
    color: 3,
    target: 15,
    unit: 'min',
    weekdays: Habit.everyDay,
    around: 19 * 60,
  ),
  (
    icon: 'walk',
    color: 6,
    target: 30,
    unit: 'min',
    weekdays: Habit.everyDay,
    around: 17 * 60 + 30,
  ),
  (
    icon: 'gym',
    color: 5,
    target: 45,
    unit: 'min',
    weekdays: _sunTueThu,
    around: 16 * 60,
  ),
  (
    icon: 'quran',
    color: 3,
    target: 2,
    unit: 'page',
    weekdays: Habit.everyDay,
    around: 5 * 60 + 30,
  ),
  (
    icon: 'stretch',
    color: 1,
    target: 10,
    unit: 'min',
    weekdays: Habit.everyDay,
    around: 8 * 60,
  ),
  (
    icon: 'sleep',
    color: 6,
    target: 1,
    unit: '',
    weekdays: Habit.everyDay,
    around: 22 * 60 + 30,
  ),
  (
    icon: 'write',
    color: 4,
    target: 1,
    unit: 'page',
    weekdays: Habit.everyDay,
    around: 22 * 60,
  ),
  (
    icon: 'mat',
    color: 4,
    target: 1,
    unit: '',
    weekdays: Habit.everyDay,
    around: 8 * 60,
  ),
  (
    icon: 'pill',
    color: 5,
    target: 1,
    unit: '',
    weekdays: Habit.everyDay,
    around: 8 * 60,
  ),
  (
    icon: 'toothbrush',
    color: 1,
    target: 2,
    unit: 'time',
    weekdays: Habit.everyDay,
    around: 22 * 60 + 30,
  ),
  (
    icon: 'plant',
    color: 1,
    target: 1,
    unit: '',
    weekdays: 1 << 1 | 1 << 4,
    around: 16 * 60,
  ),
  (
    icon: 'money',
    color: 4,
    target: 10,
    unit: 'rial',
    weekdays: Habit.everyDay,
    around: 19 * 60,
  ),
  (
    icon: 'call',
    color: 5,
    target: 1,
    unit: '',
    weekdays: 1 << 5,
    around: 16 * 60,
  ),
  (
    icon: 'pot',
    color: 4,
    target: 1,
    unit: '',
    weekdays: _sunTueThu,
    around: 17 * 60 + 30,
  ),
];

/// What a habit can be counted in, and how its wheel turns.
const habitUnits =
    <String, ({double min, double max, double step, int every, int start})>{
      'min': (min: 5, max: 120, step: 5, every: 3, start: 15),
      'page': (min: 1, max: 40, step: 1, every: 5, start: 2),
      'time': (min: 1, max: 12, step: 1, every: 3, start: 2),
      'rial': (min: 5, max: 300, step: 5, every: 4, start: 10),
    };
