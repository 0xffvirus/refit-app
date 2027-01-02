import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/models/people.dart';
import 'package:habit_game/models/program.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/recipe_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/screens/coach/coach_screen.dart';
import 'package:habit_game/screens/coach/helping_screen.dart';
import 'package:habit_game/screens/coach/sharing_screen.dart';
import 'package:habit_game/screens/recipes/recipe_screen.dart';
import 'package:habit_game/screens/recipes/shared_recipes_screen.dart';
import 'package:habit_game/screens/settings/settings_screen.dart';
import 'package:habit_game/screens/today/today_screen.dart';
import 'package:habit_game/screens/workout/import_program_screen.dart';
import 'package:habit_game/screens/workout/programs_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/people.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

/// Answers like `dibs-people`, and remembers what it was asked.
class FakeServer {
  final asked = <Map<String, dynamic>>[];
  Map<String, dynamic>? coach;
  List<Map<String, dynamic>> helped = [];
  List<Map<String, dynamic>> posted = [];
  List<Map<String, dynamic>> shared = [];
  Map<String, dynamic> look = {
    'sees': <String>[],
    'days': <Object>[],
    'days_at': null,
    'notes': <Object>[],
  };
  bool offline = false;

  /// What doesn't get through.
  String? lost;

  Iterable<Map<String, dynamic>> all(String what) =>
      asked.where((a) => a['do'] == what);

  static bool _gives(Map<String, dynamic> a) => a['do'] == 'give_program';

  Future<http.Response> _answer(http.Request request) async {
    if (offline) throw http.ClientException('offline');
    final ask = jsonDecode(request.body) as Map<String, dynamic>;
    if (ask['do'] == lost) throw http.ClientException('lost');
    asked.add(ask);
    switch (ask['do']) {
      case 'share':
        coach!['sees'] = ask['sees'];
      case 'answer':
        for (final n in coach!['notes'] as List) {
          if (n['id'] == ask['note']) n['state'] = ask['state'];
        }
      case 'post':
        posted = [
          {'source': ask['source'], 'status': 'waiting'},
        ];
      case 'unpost':
        posted = [];
      case 'connect':
        coach = makeCoach(notes: []);
      case 'stop':
        coach = null;
    }
    final answer = switch (ask['do']) {
      'mine' || 'name' || 'connect' => {
        'name': 'Sara',
        'coach': coach,
        'people': helped,
        'recipes': posted,
      },
      'code' => {'code': 'R7K4M2'},
      'find' => {'name': 'Nora'},
      'look' => look,
      'give_program' => {'code': 'R7K4M2'},
      'get_program' => {'program': asked.lastWhere(_gives)['program']},
      'browse' => {'recipes': ask['before'] == null ? shared : <Object>[]},
      _ => <String, Object?>{},
    };
    return http.Response.bytes(utf8.encode(jsonEncode(answer)), 200);
  }

  People get people =>
      People(client: MockClient(_answer), endpoint: 'https://x', recipes: true);
}

Map<String, dynamic> note(
  String id,
  String kind,
  Map<String, Object?> body, {
  bool fromCoach = true,
  bool seen = false,
  String? state,
}) => {
  'id': id,
  'from_coach': fromCoach,
  'kind': kind,
  'body': body,
  'state': state,
  'seen': seen,
  'made_at': '2027-01-02T09:00:00Z',
};

Map<String, dynamic> makeCoach({
  String name = 'Nora',
  required List<Object> notes,
}) => {
  'link': 'l1',
  'name': name,
  'sees': ['food', 'water', 'workouts', 'habits'],
  'looked_at': '2027-01-02T08:00:00Z',
  'notes': notes,
};

Map<String, dynamic> sharedRecipe({
  String id = 'r1',
  String name = 'Chicken soup',
  String by = 'Huda',
  bool mine = false,
}) => {
  'id': id,
  'by': by,
  'mine': mine,
  'made_at': '2027-01-02T08:00:00Z',
  'photo': null,
  'recipe': {
    'language': 'en',
    'name': name,
    'portions': 2,
    'minutes': 30,
    'ingredients': [
      {
        'name': 'Chicken',
        'amount': 400,
        'unit': 'g',
        'key': null,
        'calories': 660,
        'protein': 124,
        'carbs': 0,
        'fat': 14,
      },
    ],
    'steps': [
      {'text': 'Boil it.', 'minutes': 25},
    ],
  },
};

void main() {
  late FakeServer server;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'people_key': 'k'});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    server = FakeServer();
    People.instance = server.people;
  });
  tearDown(() => People.instance = People());

  Future<BuildContext> show(WidgetTester tester, Widget screen) async {
    tester.view
      ..physicalSize = const Size(393, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(People.instance.sync);
    await tester.pumpWidget(refit(screen));
    await settle(tester);
    return tester.element(find.byType(screen.runtimeType));
  }

  Future<void> press(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  test('only what is shared is sent, and never prayer', () async {
    final habits = HabitProvider();
    await habits.addHabit('Reading', icon: 'book');
    await habits.addHabit('Quran', icon: 'quran');
    await habits.addHabit('صلاة الضحى');
    await habits.addHabit('Therapy');
    await People.instance.hideHabits({habits.habits.last.id});
    // One for a single day is not missed on the other six.
    await habits.saveHabit(
      Habit(
        id: 'once',
        name: 'Weigh in',
        sortOrder: 9,
        createdAt: DateTime.now(),
        weekdays: 1 << (addDays(DateTime.now(), -1).weekday % 7),
      ),
    );
    final water = WaterProvider();
    await water.initialize();
    await water.addWater(600);

    final days = await People.lastDays({Share.water, Share.habits});
    expect(days, hasLength(7));
    expect(days.last['water'], {'ml': 600.0, 'goal': isPositive});
    expect(days.last['habits'], [
      {'name': 'Reading', 'done': false},
    ]);
    expect(days.where((d) => (d['habits'] as List).length == 2), [days[5]]);
    expect(days.last.keys, {'day', 'water', 'habits'});
    expect(await People.lastDays({}), everyElement(hasLength(1)));
  });

  test('without an address nothing is sent', () async {
    var asked = false;
    final people = People(
      endpoint: '',
      client: MockClient((_) async {
        asked = true;
        return http.Response('{}', 200);
      }),
    );
    await people.sync();
    await people.leave();
    expect((people.available, asked), (false, false));
  });

  test('the coach is there without shared recipes', () {
    for (final (endpoint, recipes, coach, shared) in [
      ('https://x', false, true, false),
      ('https://x', true, true, true),
      ('', true, false, false),
    ]) {
      final people = People(endpoint: endpoint, recipes: recipes);
      expect((people.available, people.hasRecipes), (coach, shared));
    }
  });

  test('what was known stays without internet', () async {
    server.coach = makeCoach(
      notes: [
        note('n', 'note', {'text': 'Well done'}),
      ],
    );
    await People.instance.sync();
    server.offline = true;
    final next = server.people;
    await next.load();
    await expectLater(next.sync(), throwsA(isA<PeopleException>()));
    expect(next.coachWrote, true);
    expect(next.mine!.coach!.notes.single.text, 'Well done');
  });

  testWidgets('settings has no coach without the server', (tester) async {
    await show(tester, const SettingsScreen());
    expect(find.text('Coach'), findsOneWidget);
    People.instance = People(endpoint: '');
    await tester.pumpWidget(const SizedBox());
    await show(tester, const SettingsScreen());
    expect(find.text('Coach'), findsNothing);
  });

  testWidgets('nothing is shared before it was agreed to', (tester) async {
    await show(tester, const CoachScreen());
    await tester.enterText(find.byType(TextField), 'r7k 4m2');
    await press(tester, 'Find them');
    expect(server.all('find').single['code'], 'R7K4M2');
    expect(server.all('connect'), isEmpty);
    await press(tester, 'Yes, connect');
    expect(server.all('connect').single['sees'], isNot(contains('weight')));
    expect(find.text('From \u2068Nora\u2069'), findsOneWidget);
  });

  testWidgets('a goal changes only when it is accepted', (tester) async {
    server.coach = makeCoach(
      notes: [
        note('w', 'goal', {'goal': 'water', 'amount': 3000}),
      ],
    );
    final context = await show(tester, const CoachScreen());
    final water = Provider.of<WaterProvider>(context, listen: false);
    await tester.runAsync(water.initialize);
    final before = water.dailyGoalMl;
    expect(before, isNot(3000));
    await press(tester, 'Accept');
    expect(water.dailyGoalMl, 3000);
    await press(tester, 'Undo');
    expect(water.dailyGoalMl, before);
    expect([for (final a in server.all('answer')) a['state']], ['yes', null]);
  });

  testWidgets('what was accepted holds when the news gets lost', (
    tester,
  ) async {
    server.coach = makeCoach(
      notes: [
        note('w', 'goal', {'goal': 'water', 'amount': 3000}),
      ],
    );
    final context = await show(tester, const CoachScreen());
    final water = Provider.of<WaterProvider>(context, listen: false);
    await tester.runAsync(water.initialize);
    server.lost = 'mine';
    await press(tester, 'Accept');
    expect(server.all('answer').single['state'], 'yes');
    expect(water.dailyGoalMl, 3000);
  });

  testWidgets('each habit can be kept from the coach', (tester) async {
    server.coach = makeCoach(notes: []);
    await tester.runAsync(() => HabitProvider().addHabit('Therapy'));
    await show(tester, const SharingScreen());
    await tester.dragUntilVisible(
      find.text('Therapy'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await settle(tester);
    await press(tester, 'Therapy');
    final days = server.all('mine').last['days'] as List;
    expect((days.last as Map)['habits'], isEmpty);
  });

  testWidgets('home says that a letter came', (tester) async {
    server.coach = makeCoach(
      notes: [
        note('n', 'note', {'text': 'Well done'}),
      ],
    );
    final context = await show(tester, const TodayScreen());
    await tester.runAsync(() async {
      await Provider.of<HabitProvider>(context, listen: false).initialize();
      if (!context.mounted) return;
      await Provider.of<WaterProvider>(context, listen: false).initialize();
      if (!context.mounted) return;
      await Provider.of<FoodProvider>(context, listen: false).load();
    });
    await settle(tester);
    expect(find.textContaining('Nora'), findsWidgets);
  });

  testWidgets('a coach sees a day and can write', (tester) async {
    server
      ..helped = [
        {
          'link': 'l2',
          'name': 'Omar',
          'days_at': '2027-01-02T08:00:00Z',
          'unread': 0,
        },
      ]
      ..look = {
        'sees': ['water'],
        'days': [
          {
            'day': '2027-01-02',
            'water': {'ml': 1500, 'goal': 2500},
          },
        ],
        'days_at': '2027-01-02T08:00:00Z',
        'notes': <Object>[],
      };
    await show(tester, const HelpingScreen());
    await press(tester, 'Omar');
    expect(find.text('1,500 of 2,500 ml'), findsOneWidget);
    expect(find.text('Food'), findsNothing);
    await press(tester, 'To \u2068Omar\u2069');
    await tester.enterText(find.byType(TextField), 'Drink up');
    await press(tester, 'Send');
    expect(server.all('note').single['note'], {
      'kind': 'note',
      'body': {'text': 'Drink up'},
    });
  });

  testWidgets('a shared recipe is added, shared and taken back', (
    tester,
  ) async {
    server.shared = [sharedRecipe()];
    final context = await show(tester, const SharedRecipesScreen());
    final recipes = Provider.of<RecipeProvider>(context, listen: false);
    expect(find.textContaining('Huda'), findsOneWidget);
    await press(tester, 'Make this');
    await press(tester, 'Add to mine');
    final own = recipes.own.single;
    expect(
      (own.name, own.portion.calories, own.id == 'r1'),
      ('Chicken soup', 330, false),
    );

    await tester.tap(find.bySemanticsLabel('More').first);
    await settle(tester);
    await press(tester, 'Share with everyone');
    await press(tester, 'Send');
    expect(server.all('post').single['source'], own.id);

    // It does not stay with everyone when it is deleted here.
    await tester.tap(find.bySemanticsLabel('More').first);
    await settle(tester);
    expect(find.text('Waiting to be looked at'), findsOneWidget);
    server.offline = true;
    await press(tester, 'Delete');
    expect(recipes.own, hasLength(1));
    server.offline = false;
    await tester.tap(find.bySemanticsLabel('More').first);
    await settle(tester);
    await press(tester, 'Delete');
    expect(server.all('unpost').single['source'], own.id);
    expect(recipes.own, isEmpty);
  });

  testWidgets('a recipe can be reported', (tester) async {
    server.shared = [sharedRecipe()];
    await show(tester, const SharedRecipesScreen());
    await press(tester, 'Make this');
    await tester.tap(find.bySemanticsLabel('More').first);
    await settle(tester);
    await press(tester, 'Report');
    await press(tester, 'Adverts or spam');
    expect(server.all('report').single, {
      'do': 'report',
      'why': 'spam',
      'recipe': 'r1',
    });
    expect(find.byType(RecipeScreen), findsNothing);
  });

  test('a code is found in a whole message', () {
    for (final text in [
      'R7K4M2',
      ' r7k 4m2 ',
      'A workout program for you. The code: R7K 4M2\nOpen Dibs.',
      'برنامج تمارين لك. الرمز: R7K 4M2\nافتح دبس.',
    ]) {
      expect(codeIn(text), 'R7K4M2', reason: text);
    }
    expect(codeIn('R7K 4M'), isNull);
    expect(codeIn(''), isNull);
  });

  testWidgets('a program goes to a friend with a code', (tester) async {
    final context = await show(tester, const ProgramsScreen());
    final workouts = Provider.of<WorkoutProvider>(context, listen: false);
    await tester.runAsync(
      () => workouts.addProgram(
        Program.make(TrainingSplit.own, 3, Kit.gym).copyWith(
          name: 'Strong',
          days: List.filled(7, const DayKind('Push A')),
          lists: {
            const DayKind('Push A'): [
              PlanItem.of('squat'),
              PlanItem.of('Kettlebell halo'),
            ],
          },
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('More').last);
    await settle(tester);
    await press(tester, 'Send to a friend');
    expect(server.all('give_program'), isEmpty);
    await press(tester, 'Make a code');
    expect(find.text('R7K 4M2'), findsOneWidget);
    Navigator.pop(tester.element(find.text('R7K 4M2')));
    await settle(tester);

    await press(tester, 'Import');
    await tester.enterText(find.byType(TextField), 'Here: R7K 4M2, enjoy');
    await press(tester, 'Get the program');
    expect(server.all('get_program').single['code'], 'R7K4M2');
    expect(find.text('Push A'), findsWidgets);
    expect(find.textContaining('new to Dibs'), findsOneWidget);
    // What isn't known can be swapped.
    await press(tester, 'Kettlebell halo');
    await tester.enterText(find.byType(TextField), 'bench press');
    await settle(tester);
    await tester.tap(find.text('Bench press').last);
    await settle(tester);
    await press(tester, 'Use this program');
    expect(workouts.programs, hasLength(2));
    expect(workouts.program!.name, 'Strong');
    expect(
      [
        for (final i in workouts.program!.listOf(const DayKind('Push A')))
          i.exercise,
      ],
      ['squat', 'bench_press'],
    );

    // Everything of it can be taken off the server.
    await tester.runAsync(People.instance.leave);
    expect(server.all('forget'), hasLength(1));
  });
}
