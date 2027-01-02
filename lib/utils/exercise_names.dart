import 'exercises.dart';

/// What others call it, and what it is called here. Whole words, in this
/// order.
const _same = {
  'skullcrushers?': 'skull crusher',
  'flyes?|flys|flies|flye': 'fly',
  'rdls?': 'romanian deadlift',
  'ohp|military press|strict press': 'overhead press',
  'bss': 'bulgarian split squat',
  'dbs?': 'dumbbell',
  'bb': 'barbell',
  'kb': 'kettlebell',
  'trx': 'suspension',
  'hex bar': 'trap bar',
  'ez ?bar|ez barbell': 'ez bar',
  'lever|leverage': 'machine',
  'sled': 'machine',
  'weighted bodyweight': 'weighted',
  'hyper extensions?|hyperextensions?': 'back extension',
  'reverse pec deck': 'rear delt machine',
  'pec deck|butterfly': 'pec deck',
  'rear delt reverse fly|rear delt raise|rear lateral raise|reverse fly':
      'rear delt fly',
  'push ups?|pushups?|press ups?': 'pushup',
  'pull ups?|pullups?': 'pullup',
  'chin ups?|chinups?': 'chinup',
  'sit ups?|situps?': 'situp',
  'step ups?|stepups?': 'stepup',
  'muscle ups?': 'muscleup',
  'pull downs?|pulldowns?': 'pulldown',
  'press ?downs?|push downs?': 'pushdown',
  'pull through': 'pullthrough',
  'kick backs?': 'kickback',
  'good mornings?': 'goodmorning',
  't row': 't bar row',
  'one (arm|leg)': 'single \$1',
  'unilateral': 'single',
  'plate loaded': 'machine iso lateral',
  'pull ?aparts?': 'pull apart',
  'palloff': 'pallof',
  'jack knife': 'jackknife',
  'spiderman pushup': 'spiderman',
  'low to high|down to up': 'upward',
  'high to low|up to down': 'downward',
  'seated overhead press dumbbell|seated dumbbell overhead press':
      'dumbbell shoulder press',
  'straight leg deadlift|stiff legged deadlift': 'stiff leg deadlift',
  'side lateral raise': 'lateral raise',
  'chest dip': 'dip',
  'machine seated fly': 'pec deck',
};
final _others = [
  for (final MapEntry(:key, :value) in _same.entries)
    (RegExp('\\b(?:$key)\\b'), value),
];

/// What it is done with, which counts apart from what is done.
const _tools = {
  'barbell',
  'dumbbell',
  'machine',
  'cable',
  'smith',
  'band',
  'kettlebell',
  'suspension',
  'plate',
  'landmine',
  'ring',
};

/// How much a word says about which exercise it is, when that isn't 1.
const _weights = {
  'incline': 1.4,
  'decline': 1.4,
  'reverse': 1.4,
  'single': 1.4,
  'close': 1.4,
  'wide': 1.4,
  'assisted': 1.4,
  'weighted': 1.4,
  'wrist': 1.4,
  'overhead': 0.9,
  'arm': 0.5,
  'ez': 0.8,
  'bench': 0.5,
  'standing': 0.2,
  'grip': 0.2,
  'bar': 0.2,
  'exercise': 0.1,
  'the': 0.0,
  'on': 0.0,
  'with': 0.0,
  'and': 0.0,
  'to': 0.0,
  'of': 0.0,
  'a': 0.0,
  'version': 0.0,
  'male': 0.0,
  'female': 0.0,
  'attachment': 0.1,
  'seated': 0.5,
  'lying': 0.5,
  'bent': 0.3,
  'over': 0.3,
  'bicep': 0.3,
  'tricep': 0.4,
  'bodyweight': 0.5,
  'shoulder': 0.7,
  'medium': 0.1,
  'neutral': 0.2,
  'parallel': 0.3,
  'alternating': 0.2,
  'alternate': 0.2,
  'trainer': 0.2,
  'full': 0.2,
};

/// What the body does. One of these is never mistaken for another.
const _moves = {
  'press',
  'row',
  'curl',
  'fly',
  'squat',
  'deadlift',
  'lunge',
  'extension',
  'raise',
  'pulldown',
  'pushdown',
  'pullup',
  'chinup',
  'pushup',
  'situp',
  'stepup',
  'dip',
  'crunch',
  'shrug',
  'kickback',
  'crossover',
  'pullover',
  'thrust',
  'bridge',
  'snatch',
  'clean',
  'jerk',
  'swing',
  'plank',
  'twist',
  'jump',
  'walk',
  'carry',
};

typedef _Name = ({Set<String> words, Set<String> tools});

_Name _read(String name) {
  // "Squats (Barbell)", "bench_press" and "Push-Up" are all a few words.
  var text = name.toLowerCase().replaceAll(RegExp("[’']"), '');
  text = text.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();
  for (final (from, to) in _others) {
    text = text.replaceAllMapped(
      from,
      (m) => to.replaceAll(r'$1', m.groupCount > 0 ? m[1] ?? '' : ''),
    );
  }
  final words = {
    for (final w in text.split(' '))
      if (w.isNotEmpty)
        w.length > 3 && w.endsWith('s') && !w.endsWith('ss')
            ? w.substring(0, w.length - 1)
            : w,
  };
  final tools = words.intersection(_tools);
  return (
    words: words.difference(tools),
    // A Smith machine is not any machine.
    tools: tools.contains('smith') ? {'smith'} : tools,
  );
}

/// Whether they can't be the same, however many words they share.
bool _differ(Set<String> a, Set<String> b) {
  final (one, other) = (a.intersection(_moves), b.intersection(_moves));
  return one.isNotEmpty &&
          other.isNotEmpty &&
          one.intersection(other).isEmpty ||
      a.contains('arm') && b.contains('leg') && !b.contains('arm') ||
      a.contains('leg') && b.contains('arm') && !a.contains('arm');
}

double _weigh(Iterable<String> words) =>
    words.fold(0, (sum, w) => sum + (_weights[w] ?? 1));

/// Every name of every exercise, and what each is done with.
final _known = [
  for (final MapEntry(:key, value: e) in exercises.entries)
    for (final (i, name) in [e.en, ...e.aka].indexed)
      if (_read(name) case final read when i == 0 || _weigh(read.words) >= 1)
        (
          key: key,
          words: read.words,
          tools: {
            ...read.tools,
            if (read.tools.isEmpty) ..._read(e.en).tools,
            for (final other in e.aka)
              if (_read(other) case (
                :final words,
                :final tools,
              ) when words.isEmpty)
                ...tools,
          },
          equipment: e.equipment,
          other: i > 0,
        ),
];

/// The exercise another app means with [name], or null when none is close
/// enough. Better none than a wrong one: whoever asks can choose it.
String? exerciseNamed(String name) {
  if (exercises.containsKey(name)) return name;
  final asked = _read(name);
  final all = _weigh(asked.words);
  if (all == 0) return null;
  String? best;
  var most = 0.0;
  for (final e in _known) {
    final shared = _weigh(asked.words.intersection(e.words));
    if (shared == 0 || _differ(asked.words, e.words)) continue;
    var score = 2 * shared / (all + _weigh(e.words));
    score += _fits(asked.tools, e.tools, e.equipment);
    if (e.other) score -= 0.02;
    if (score > most + 1e-9) (best, most) = (e.key, score);
  }
  return most >= 0.7 ? best : null;
}

/// More when it is done with the same thing, less when it is not.
double _fits(Set<String> asked, Set<String> has, Equipment of) {
  if (asked.isEmpty) return 0;
  if (asked.intersection(has).isNotEmpty) return 0.12;
  if (has.isNotEmpty) return -0.31;
  final usual = switch (of) {
    Equipment.barbell => asked.contains('barbell'),
    Equipment.dumbbells => asked.contains('dumbbell'),
    Equipment.kettlebell => asked.contains('kettlebell'),
    Equipment.bands => asked.contains('band'),
    Equipment.machine => asked.contains('machine') || asked.contains('cable'),
    Equipment.none || Equipment.other => false,
  };
  return usual ? 0.1 : -0.31;
}
