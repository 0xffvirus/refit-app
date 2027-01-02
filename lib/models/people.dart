import 'recipe.dart';

/// What somebody can show their coach. The names are sent.
enum Share { food, water, workouts, habits, weight }

Set<Share> _shares(Object? list) => {
  for (final name in list as List) Share.values.byName(name as String),
};

DateTime? _time(Object? text) =>
    text == null ? null : DateTime.parse(text as String).toLocal();

enum NoteKind { note, goal, program }

/// A goal a coach can suggest. The names are sent.
enum GoalKind { water, calories, protein, steps }

/// Something said between somebody and their coach.
class Note {
  final String id;
  final bool fromCoach;
  final NoteKind kind;
  final Map<String, dynamic> body;

  /// Whether a goal or a program was taken. Null when it wasn't answered.
  final bool? taken;
  final bool seen;
  final DateTime at;

  const Note({
    required this.id,
    required this.fromCoach,
    required this.kind,
    required this.body,
    this.taken,
    this.seen = false,
    required this.at,
  });

  String get text => body['text'] as String;
  GoalKind get goal => GoalKind.values.byName(body['goal'] as String);
  double get amount => (body['amount'] as num).toDouble();

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] as String,
    fromCoach: json['from_coach'] as bool,
    kind: NoteKind.values.byName(json['kind'] as String),
    body: json['body'] as Map<String, dynamic>,
    taken: switch (json['state']) {
      'yes' => true,
      'no' => false,
      _ => null,
    },
    seen: json['seen'] as bool,
    at: _time(json['made_at'])!,
  );

  static List<Note> list(Object? json) => [
    for (final n in json as List) Note.fromJson(n as Map<String, dynamic>),
  ];
}

/// The coach of this person.
typedef Coach = ({
  String link,
  String name,
  Set<Share> sees,
  DateTime? lookedAt,
  List<Note> notes,
});

/// Somebody this person coaches.
typedef Helped = ({String link, String name, DateTime? sharedAt, int unread});

enum PostStatus { waiting, up, down }

/// An own recipe that was sent to everyone. [source] is its ID on this phone.
typedef Posted = ({String source, PostStatus status});

/// Everything the server knows that this person may see.
class Mine {
  final String name;
  final Coach? coach;
  final List<Helped> people;
  final List<Posted> recipes;

  const Mine({
    required this.name,
    this.coach,
    this.people = const [],
    this.recipes = const [],
  });

  PostStatus? statusOf(String recipe) {
    for (final r in recipes) {
      if (r.source == recipe) return r.status;
    }
    return null;
  }

  factory Mine.fromJson(Map<String, dynamic> json) => Mine(
    name: json['name'] as String,
    coach: switch (json['coach']) {
      final Map<String, dynamic> c => (
        link: c['link'] as String,
        name: c['name'] as String,
        sees: _shares(c['sees']),
        lookedAt: _time(c['looked_at']),
        notes: Note.list(c['notes']),
      ),
      _ => null,
    },
    people: [
      for (final p in json['people'] as List)
        (
          link: p['link'] as String,
          name: p['name'] as String,
          sharedAt: _time(p['days_at']),
          unread: p['unread'] as int,
        ),
    ],
    recipes: [
      for (final r in json['recipes'] as List)
        (
          source: r['source'] as String,
          status: PostStatus.values.byName(r['status'] as String),
        ),
    ],
  );
}

typedef SharedSet = ({String exercise, double weight, int reps, int sets});

/// One day as a coach sees it. Null is not shared, or not there.
class SharedDay {
  final DateTime day;
  final ({double kcal, double goal})? food;
  final ({double ml, double goal})? water;
  final List<SharedSet>? workouts;
  final List<({String name, bool done})>? habits;
  final double? weight;

  const SharedDay({
    required this.day,
    this.food,
    this.water,
    this.workouts,
    this.habits,
    this.weight,
  });

  factory SharedDay.fromJson(Map<String, dynamic> json) {
    double number(Object? n) => (n as num).toDouble();
    return SharedDay(
      day: DateTime.parse(json['day'] as String),
      food: switch (json['food']) {
        final Map<String, dynamic> f => (
          kcal: number(f['kcal']),
          goal: number(f['goal']),
        ),
        _ => null,
      },
      water: switch (json['water']) {
        final Map<String, dynamic> w => (
          ml: number(w['ml']),
          goal: number(w['goal']),
        ),
        _ => null,
      },
      workouts: switch (json['workouts']) {
        final List<dynamic> sets => [
          for (final s in sets)
            (
              exercise: s['exercise'] as String,
              weight: number(s['weight']),
              reps: number(s['reps']).round(),
              sets: number(s['sets']).round(),
            ),
        ],
        _ => null,
      },
      habits: switch (json['habits']) {
        final List<dynamic> habits => [
          for (final h in habits)
            (name: h['name'] as String, done: h['done'] as bool),
        ],
        _ => null,
      },
      weight: switch (json['weight']) {
        final num kg => kg.toDouble(),
        _ => null,
      },
    );
  }
}

/// What a coach sees of one person.
typedef Look = ({
  Set<Share> sees,
  List<SharedDay> days,
  DateTime? sharedAt,
  List<Note> notes,
});

Look lookFromJson(Map<String, dynamic> json) => (
  sees: _shares(json['sees']),
  days: [
    for (final d in json['days'] as List)
      SharedDay.fromJson(d as Map<String, dynamic>),
  ],
  sharedAt: _time(json['days_at']),
  notes: Note.list(json['notes']),
);

/// A recipe somebody else wrote. Its photo is an address.
typedef SharedRecipe = ({Recipe recipe, String by, bool mine, String madeAt});

SharedRecipe sharedRecipeFromJson(Map<String, dynamic> json) {
  final r = json['recipe'] as Map<String, dynamic>;
  return (
    recipe: Recipe(
      id: json['id'] as String,
      name: r['name'] as String,
      portions: r['portions'] as int,
      minutes: r['minutes'] as int,
      ingredients: [
        for (final i in r['ingredients'] as List)
          Ingredient.fromJson(i as Map<String, dynamic>),
      ],
      steps: [
        for (final s in r['steps'] as List)
          RecipeStep.fromJson(s as Map<String, dynamic>),
      ],
      photos: [if (json['photo'] case final String url) url],
    ),
    by: json['by'] as String,
    mine: json['mine'] as bool,
    madeAt: json['made_at'] as String,
  );
}
