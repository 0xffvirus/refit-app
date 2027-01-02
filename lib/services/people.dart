import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';
import '../models/people.dart';
import '../models/program.dart';
import '../models/recipe.dart';
import '../utils/dates.dart';
import '../utils/habit_icons.dart';
import 'database_service.dart';
import 'plus_service.dart';

enum PeopleProblem {
  /// The code, the person or the recipe is not there any more.
  gone,

  /// Enough for today, for this person or for everyone.
  limit,

  /// More than one person is helped only with Plus.
  plus,
  banned,
  failed,
}

class PeopleException implements Exception {
  final PeopleProblem problem;
  const PeopleException(this.problem);
}

/// Coaches and recipes for everyone, through the `dibs-people` server
/// function. See supabase/functions/dibs-people.
///
/// The address comes from `--dart-define`. Without it nothing of this appears
/// in the app and nothing is ever sent.
class People extends ChangeNotifier {
  People({
    http.Client? client,
    String? endpoint,
    bool recipes = const bool.fromEnvironment('SHARED_RECIPES'),
  }) : _recipes = recipes,
       _client = client ?? http.Client(),
       _endpoint = endpoint ?? const String.fromEnvironment('PEOPLE_ENDPOINT');

  static People instance = People();

  /// Nobody signs in: this key is the account. It is only on this phone.
  /// shortcut: kept with the other settings, move it to the keychain if more
  /// than a week of numbers ever depends on it.
  static const _keyName = 'people_key';

  /// What the server last said, for when there is no internet.
  static const _lastName = 'people_last';

  /// The habits that are kept from the coach.
  static const _hiddenName = 'people_hidden';

  final http.Client _client;
  final String _endpoint;
  final bool _recipes;

  bool get available => _endpoint.isNotEmpty;

  /// Somebody has to look at each recipe first, so they are switched on apart
  /// from the coach.
  bool get hasRecipes => available && _recipes;

  /// What the server last said. Null before that, and without an account.
  Mine? mine;

  Future<String?> _key() async =>
      (await SharedPreferences.getInstance()).getString(_keyName);

  Future<bool> get hasAccount async => await _key() != null;

  /// Whether the coach, or somebody this person coaches, wrote something new.
  bool get hasPost =>
      coachWrote || (mine?.people.any((p) => p.unread > 0) ?? false);

  bool get coachWrote =>
      mine?.coach?.notes.any((n) => n.fromCoach && !n.seen) ?? false;

  /// One question to the server. Throws only a [PeopleException].
  Future<Map<String, dynamic>> ask(
    Map<String, Object?> body, {
    String? key,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${key ?? await _key() ?? newKey()}',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      final answer =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode == 200) return answer;
      throw PeopleException(switch (answer['error']) {
        'gone' => PeopleProblem.gone,
        'limit' || 'busy' => PeopleProblem.limit,
        'plus' => PeopleProblem.plus,
        'banned' => PeopleProblem.banned,
        _ => PeopleProblem.failed,
      });
    } on PeopleException {
      rethrow;
    } catch (_) {
      throw const PeopleException(PeopleProblem.failed);
    }
  }

  static String newKey() {
    final random = Random.secure();
    return base64UrlEncode([
      for (var i = 0; i < 32; i++) random.nextInt(256),
    ]).replaceAll('=', '');
  }

  Future<T> _read<T>(
    Map<String, Object?> body,
    T Function(Map<String, dynamic>) read, {
    String? key,
  }) async {
    final answer = await ask(body, key: key);
    try {
      return read(answer);
    } catch (_) {
      throw const PeopleException(PeopleProblem.failed);
    }
  }

  /// An answer that is everything this person may see.
  Future<void> _renew(Map<String, Object?> body, {String? key}) async {
    final (now, json) = await _read(
      body,
      (a) => (Mine.fromJson(a), jsonEncode(a)),
      key: key,
    );
    final prefs = await SharedPreferences.getInstance();
    if (key != null) await prefs.setString(_keyName, key);
    // Everything was deleted while it was on its way.
    if (!prefs.containsKey(_keyName)) return;
    await prefs.setString(_lastName, json);
    mine = now;
    notifyListeners();
  }

  /// What was known when the app was last open.
  Future<void> load() async {
    final last = (await SharedPreferences.getInstance()).getString(_lastName);
    try {
      mine = last == null || !available
          ? null
          : Mine.fromJson(jsonDecode(last) as Map<String, dynamic>);
    } catch (_) {
      mine = null; // from another version; the server says it again
    }
    notifyListeners();
  }

  /// Makes the account, or changes its [name].
  Future<void> setName(String name) async =>
      _renew({'do': 'name', 'name': name}, key: await _key() ?? newKey());

  /// Sends the last days to the coach, if there is one, and asks what is new.
  /// Does nothing without an account.
  Future<void> sync() async {
    if (!available || !await hasAccount) return;
    final sees = mine?.coach?.sees;
    await _renew({
      'do': 'mine',
      if (sees != null) 'days': await lastDays(sees),
    });
    // The first time it is not known yet what the coach may see.
    if (sees == null && mine?.coach != null) await sync();
  }

  /// After something was done on the server. It is done, whether or not the
  /// news comes back.
  Future<void> _news() async {
    try {
      await sync();
    } on PeopleException catch (e) {
      debugPrint('Not synced yet: ${e.problem}');
    }
  }

  // ── A coach ──

  /// The server asks RevenueCat about the ID, and does not keep it.
  Future<String> makeCode() async {
    final plus = PlusService.instance;
    return _read({
      'do': 'code',
      if (plus.isActive) 'plus': await plus.userId,
    }, (a) => a['code'] as String);
  }

  /// The name of whoever made [code].
  Future<String> find(String code) =>
      _read({'do': 'find', 'code': code}, (a) => a['name'] as String);

  Future<void> connect(String code, Set<Share> sees) async {
    await _renew({
      'do': 'connect',
      'code': code,
      'sees': [for (final s in sees) s.name],
    });
    await sync();
  }

  Future<void> share(Set<Share> sees) async {
    await ask({
      'do': 'share',
      'sees': [for (final s in sees) s.name],
    });
    await sync();
    // `sync` sent what was shared before.
    await sync();
  }

  /// Ends it, from either side.
  Future<void> stop(String link) async {
    await ask({'do': 'stop', 'link': link});
    await _news();
  }

  /// What is shared and said, and marks it as read.
  Future<Look> look(String link) async {
    final seen = await _read({'do': 'look', 'link': link}, lookFromJson);
    await _news();
    return seen;
  }

  Future<void> _send(String link, NoteKind kind, Object? body) => ask({
    'do': 'note',
    'link': link,
    'note': {'kind': kind.name, 'body': body},
  });

  Future<void> write(String link, String text) =>
      _send(link, NoteKind.note, {'text': text});

  Future<void> suggest(String link, GoalKind goal, double amount) =>
      _send(link, NoteKind.goal, {'goal': goal.name, 'amount': amount});

  Future<void> sendProgram(String link, Program program) => _send(
    link,
    NoteKind.program,
    jsonDecode(program.toMap()['data'] as String),
  );

  /// Says whether a goal or a program was taken. Null takes that back.
  Future<void> answer(String note, bool? taken) async {
    await ask({
      'do': 'answer',
      'note': note,
      'state': switch (taken) {
        true => 'yes',
        false => 'no',
        null => null,
      },
    });
    await _news();
  }

  // ── Recipes ──

  Future<List<SharedRecipe>> browse({
    required bool arabic,
    String search = '',
    String? before,
  }) => _read(
    {
      'do': 'browse',
      'language': arabic ? 'ar' : 'en',
      'search': search,
      'before': ?before,
    },
    (a) => [
      for (final r in a['recipes'] as List)
        sharedRecipeFromJson(r as Map<String, dynamic>),
    ],
  );

  Future<void> post(
    Recipe recipe, {
    required bool arabic,
    Uint8List? photo,
  }) async {
    await ask({
      'do': 'post',
      'source': recipe.id,
      'recipe': {
        'language': arabic ? 'ar' : 'en',
        'name': recipe.name,
        'portions': recipe.portions,
        'minutes': recipe.minutes,
        'ingredients': [for (final i in recipe.ingredients) i.toJson()],
        'steps': [for (final s in recipe.steps) s.toJson()],
      },
      if (photo != null) 'photo': base64Encode(photo),
    });
    await _news();
  }

  Future<void> unpost(String recipe) async {
    await ask({'do': 'unpost', 'source': recipe});
    await _news();
  }

  /// [link] is somebody one is connected with; that ends with it.
  Future<void> report(String why, {String? recipe, String? link}) async {
    await ask({'do': 'report', 'why': why, 'recipe': ?recipe, 'link': ?link});
    await _news();
  }

  Future<void> block(String recipe) => ask({'do': 'block', 'recipe': recipe});

  // ── Programs for a friend ──

  /// Nobody needs a name for these, so they have a key of their own.
  static const _programsName = 'programs_key';

  Future<String> _programsKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_programsName) ?? newKey();
    await prefs.setString(_programsName, key);
    return key;
  }

  /// A code for [program]. It stays the same when it is given again.
  Future<String> giveProgram(Program program) async => _read(
    {
      'do': 'give_program',
      'source': program.id.isEmpty ? 'first' : program.id,
      'program': program.toJson(),
    },
    (a) => a['code'] as String,
    key: await _programsKey(),
  );

  Future<Program> getProgram(String code) async => _read(
    {'do': 'get_program', 'code': code},
    (a) => Program.fromJson(a['program'] as Map<String, dynamic>),
    key: await _programsKey(),
  );

  /// Nobody gets it after that.
  Future<void> reportProgram(String code, String why) async => ask({
    'do': 'report_program',
    'code': code,
    'why': why,
  }, key: await _programsKey());

  /// Takes everything of this person off the server.
  Future<void> leave() async {
    if (!available) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_programsName) case final key?) {
      await ask({'do': 'forget'}, key: key);
      await prefs.remove(_programsName);
    }
    if (!await hasAccount) return;
    await ask({'do': 'leave'});
    await prefs.remove(_keyName);
    await prefs.remove(_lastName);
    mine = null;
    notifyListeners();
  }

  // ── What the coach sees ──

  /// The habits a coach can see. Prayer and Quran are never among them.
  static Future<List<Habit>> habitsToShare() async => [
    for (final h in await DatabaseService().fetchAllHabits())
      if (!h.archived && !isPrayer(h.icon, h.name)) h,
  ];

  /// The ids of those the person keeps to themselves.
  static Future<Set<String>> hiddenHabits() async => {
    ...?(await SharedPreferences.getInstance()).getStringList(_hiddenName),
  };

  Future<void> hideHabits(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_hiddenName, [...ids]);
    await sync();
  }

  /// The last seven days of what is in [sees], today last. Prayer and Quran
  /// are never in it.
  static Future<List<Map<String, Object?>>> lastDays(Set<Share> sees) async {
    final db = DatabaseService();
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) addDays(now, -i)];
    Future<Map<String, double>> values(String table, String column) =>
        db.fetchDailyValues(table, column, days.first, days.last);

    final food = sees.contains(Share.food)
        ? await values('nutrition_entries', 'calories')
        : null;
    final kcalGoal = (await db.fetchMacroTargets())['calories'] ?? 0;
    final water = sees.contains(Share.water)
        ? await values('water_entries', 'amount_ml')
        : null;
    final waterGoal = await db.fetchWaterGoal();
    final weight = sees.contains(Share.weight)
        ? await values('weight_entries', 'weight')
        : null;

    final sets = <String, Map<(String, double, int), int>>{};
    if (sees.contains(Share.workouts)) {
      final dayOf = {
        for (final w in await db.fetchWorkouts()) w.id: dateKey(w.date),
      };
      for (final set in await db.fetchWorkoutSets()) {
        final same = sets[dayOf[set.workoutId] ?? ''] ??= {};
        final key = (set.exercise, set.weight, set.reps);
        same[key] = (same[key] ?? 0) + 1;
      }
    }
    final hidden = await hiddenHabits();
    final habits = sees.contains(Share.habits)
        ? [
            for (final h in await habitsToShare())
              if (!hidden.contains(h.id)) h,
          ]
        : null;
    final done = {
      if (habits != null)
        for (final e in await db.fetchHabitEntries())
          if (e.completed) (e.habitId, dateKey(e.date)),
    };

    String cut(String text, int most) =>
        text.length <= most ? text : text.substring(0, most);
    return [
      for (final day in days.map(dateKey))
        {
          'day': day,
          if (food != null) 'food': {'kcal': food[day] ?? 0, 'goal': kcalGoal},
          if (water != null)
            'water': {'ml': water[day] ?? 0, 'goal': waterGoal},
          if (sees.contains(Share.workouts))
            'workouts': [
              for (final MapEntry(key: (exercise, kg, reps), value: count)
                  in (sets[day] ?? const {}).entries.take(40))
                {
                  'exercise': cut(exercise, 60),
                  'weight': kg,
                  'reps': reps,
                  'sets': count,
                },
            ],
          if (habits != null)
            'habits': [
              // One for some days of the week is not missed on the others.
              for (final h in habits.take(40))
                if (done.contains((h.id, day)) ||
                    !h.isWeekly && h.isDueOn(DateTime.parse(day)))
                  {
                    'name': cut(h.name, 120),
                    'done': done.contains((h.id, day)),
                  },
            ],
          'weight': ?weight?[day],
        },
    ];
  }
}
