import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/providers/fitness_provider.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/screens/plus/plus_screen.dart';
import 'package:habit_game/screens/progress/letter_screen.dart';
import 'package:habit_game/screens/tell/landing.dart';
import 'package:habit_game/screens/tell/tell_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/ears.dart';
import 'package:habit_game/services/plus_service.dart';
import 'package:habit_game/services/refit_ai.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:habit_game/utils/world.dart';
import 'package:habit_game/widgets/marked_text.dart';
import 'package:habit_game/widgets/ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';
import 'plus_test.dart' show FakePlus;

class _Ears extends Ears {
  bool able = true;
  late ValueChanged<String> words;
  late VoidCallback end;

  @override
  Future<bool> listen({
    required bool arabic,
    required ValueChanged<String> onWords,
    required VoidCallback onEnd,
  }) async {
    words = onWords;
    end = onEnd;
    return able;
  }

  @override
  Future<void> stop() async => end();
  @override
  Future<void> cancel() async {}
}

Map<String, Object?> _item(
  String kind,
  String quote,
  num amount, [
  String which = '',
]) => {
  'kind': kind,
  'quote': quote,
  'amount': amount,
  'which': which,
  'reps': 0,
  'sets': 0,
  'protein': 0,
  'carbs': 0,
  'fat': 0,
};

Map<String, Object?> _told({
  List<Object?> items = const [],
  Object? question,
  String answer = 'none',
  String missed = '',
}) => {
  'items': items,
  'question': question,
  'answer': answer,
  'missed': missed,
};

void main() {
  late _Ears ears;
  final sent = <Map<String, dynamic>>[];

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'ai_consent_tell': true});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    PlusService.instance = FakePlus();
    Ears.instance = ears = _Ears();
    sent.clear();
  });

  tearDown(() => PlusService.instance = PlusService());

  /// An AI that gives these answers, one after the other.
  RefitAi ai(List<(int, Object?)> answers) => RefitAi(
    client: MockClient((request) async {
      sent.add(jsonDecode(request.body) as Map<String, dynamic>);
      final (status, body) = answers.removeAt(0);
      return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
    }),
  );

  void phone(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> say(WidgetTester tester, String words) async {
    await tester.enterText(find.byType(TextField), words);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    for (var i = 0; i < 5; i++) {
      await settle(tester);
    }
  }

  Finder button(Pattern label) => find.byWidgetPredicate(
    (w) => w is Pressable && (w.label?.startsWith(label) ?? false),
  );

  testWidgets('every kind is logged and can be taken back', (tester) async {
    phone(tester);
    await tester.pumpWidget(refit(const Scaffold()));
    await tester.pump();
    final context = tester.element(find.byType(Scaffold));
    final water = context.read<WaterProvider>();
    final food = context.read<FoodProvider>();
    final habits = context.read<HabitProvider>();
    final fitness = context.read<FitnessProvider>();
    final workouts = context.read<WorkoutProvider>();
    final today = addDays(DateTime.now(), 0);
    await tester.runAsync(() async {
      await habits.addHabit('Reading', icon: 'book');
      await habits.addHabit('Fajr prayer', icon: 'mosque');
      final reading = habits.habits.first;
      final landing = Landing(context);

      Future<void> check(Said said, num Function() value, num expected) async {
        final before = value();
        final landed = (await landing.log(said))!;
        expect(value(), expected, reason: '${said.kind}');
        await landed.undo!();
        expect(value(), before, reason: '${said.kind} taken back');
      }

      await check(
        const Said(SaidKind.water, amount: 500),
        () => water.totalMl,
        500,
      );
      await check(
        const Said(SaidKind.food, amount: 620, which: 'Shawarma', protein: 35),
        () => food.total.calories,
        620,
      );
      await check(
        const Said(SaidKind.habit, amount: 0, which: 'Reading'),
        () => habits.progressOn(reading, today),
        1,
      );
      await check(
        const Said(SaidKind.mood, amount: 4),
        () => habits.getDailyLogForDate(today)?.mood ?? 0,
        4,
      );
      await check(
        const Said(SaidKind.sleep, amount: 7.5),
        () => habits.getDailyLogForDate(today)?.sleepHours ?? 0,
        7.5,
      );
      await check(
        const Said(SaidKind.weight, amount: 80.5),
        () => fitness.latestWeight?.weight ?? 0,
        80.5,
      );
      await check(
        const Said(
          SaidKind.set,
          amount: 80,
          which: 'bench_press',
          reps: 8,
          sets: 3,
        ),
        () => workouts.finishedOn(today) == null
            ? 0
            : workouts.setsOf(workouts.finishedOn(today)!.id).length,
        3,
      );
      // The workout that only held these sets went with them.
      expect(workouts.finishedOn(today), isNull);

      // A habit that is not there is left out, and prayer is without the pet.
      expect(
        await landing.log(
          const Said(SaidKind.habit, amount: 0, which: 'Chess'),
        ),
        isNull,
      );
      final prayer = await landing.log(
        const Said(SaidKind.habit, amount: 0, which: 'Fajr prayer'),
      );
      expect(prayer!.act, isNull);
      // Said again, it was there already and there is nothing to take back.
      final again = await landing.log(
        const Said(SaidKind.habit, amount: 0, which: 'Fajr prayer'),
      );
      expect(again!.undo, isNull);
    });
  });

  testWidgets('mood and sleep are taken back on their own, on the habit day', (
    tester,
  ) async {
    // As after midnight while fasting, when the day is still yesterday.
    final day = addDays(DateTime.now(), -1);
    final habits = HabitProvider(clock: () => day);
    await tester.pumpWidget(
      refit(
        ChangeNotifierProvider.value(value: habits, child: const Scaffold()),
      ),
    );
    await tester.pump();
    final context = tester.element(find.byType(Scaffold));
    await tester.runAsync(() async {
      await habits.addHabit('Reading', icon: 'book');
      final landing = Landing(context);
      await landing.log(
        const Said(SaidKind.habit, amount: 0, which: 'Reading'),
      );
      expect(habits.progressOn(habits.habits.first, day), 1);

      final mood = await landing.log(const Said(SaidKind.mood, amount: 4));
      final sleep = await landing.log(const Said(SaidKind.sleep, amount: 7.5));
      await mood!.undo!();
      expect(habits.getDailyLogForDate(day)!.mood, 0);
      expect(habits.getDailyLogForDate(day)!.sleepHours, 7.5);
      await sleep!.undo!();
      expect(habits.getDailyLogForDate(day)!.mood, 0);
      expect(habits.getDailyLogForDate(day)!.sleepHours, 0);
    });
  });

  testWidgets('a spoken sentence lands, and one part is taken back', (
    tester,
  ) async {
    phone(tester);
    final answers = ai([
      (
        200,
        _told(
          items: [
            _item('water', '500 ml', 500),
            _item('food', 'chicken shawarma', 620, 'Chicken shawarma'),
          ],
          missed: 'saw my uncle',
        ),
      ),
    ]);
    await tester.pumpWidget(refit(TellScreen(ai: answers)));
    await settle(tester);
    final context = tester.element(find.byType(TellScreen));
    await tester.tap(button('Speak'));
    await tester.pump();
    ears.words('I drank 500 ml');
    await tester.pump();
    expect(find.text('Listening'), findsOneWidget);
    ears.words('I drank 500 ml, had a chicken shawarma and saw my uncle');
    await tester.tap(find.text('Listening'));
    for (var i = 0; i < 5; i++) {
      await settle(tester);
    }
    expect(sent.single['kind'], 'tell');
    expect(sent.single['exercises'], contains('bench_press'));
    expect(sent.single['pounds'], isFalse);
    expect(find.text('Both logged.'), findsOneWidget);
    expect(find.text('I left out “saw my uncle”.'), findsOneWidget);
    expect(
      tester.widget<MarkedText>(find.byType(MarkedText)).marks,
      hasLength(3),
    );
    expect(context.read<WaterProvider>().totalMl, 500);
    expect(context.read<FoodProvider>().total.calories, 620);

    await tester.tap(button('Undo: 500 ml'));
    await settle(tester);
    expect(context.read<WaterProvider>().totalMl, 0);
    expect(context.read<FoodProvider>().total.calories, 620);
    expect(find.text('Taken back.'), findsOneWidget);
  });

  testWidgets('a question keeps what was logged before it', (tester) async {
    phone(tester);
    final answers = ai([
      (
        200,
        _told(
          items: [_item('water', '500 ml', 500)],
          question: {
            'text': 'How heavy was the bar?',
            'options': [
              {'label': '60 kg', 'say': 'bench 60 for 8'},
              {'label': '80 kg', 'say': 'bench 80 for 8'},
            ],
          },
        ),
      ),
      (
        200,
        _told(
          items: [
            {..._item('set', 'bench 80 for 8', 80, 'bench_press'), 'reps': 8}
              ..['sets'] = 1,
          ],
        ),
      ),
    ]);
    await tester.pumpWidget(refit(TellScreen(ai: answers)));
    await settle(tester);
    await say(tester, 'Drank 500 ml and did bench');
    await tester.tap(find.text('80 kg'));
    for (var i = 0; i < 5; i++) {
      await settle(tester);
    }
    expect(sent.last['text'], 'bench 80 for 8');
    expect(button('Undo: 500 ml'), findsOneWidget);
    expect(find.text('Bench press'), findsOneWidget);
  });

  testWidgets('Plus is shown once, after the first thing he did', (
    tester,
  ) async {
    phone(tester);
    final water = _told(items: [_item('water', '500 ml', 500)]);
    final answers = ai([(200, _told()), (200, water), (200, water)]);
    await tester.pumpWidget(refit(const Scaffold()));
    await settle(tester);
    Future<void> tell(String words) async {
      open(tester.element(find.byType(Scaffold)), TellScreen(ai: answers));
      await settle(tester);
      await say(tester, words);
      expect(find.byType(PlusScreen), findsNothing);
      await tester.tap(button('Close'));
      await settle(tester);
    }

    await tell('hmm');
    expect(find.byType(PlusScreen), findsNothing);
    await tell('Drank 500 ml');
    expect(find.byType(PlusScreen), findsOneWidget);
    await tester.tap(button('Back'));
    await settle(tester);
    await tell('Drank 500 ml');
    expect(find.byType(PlusScreen), findsNothing);
  });

  testWidgets('a sample only fills the field', (tester) async {
    phone(tester);
    await tester.pumpWidget(refit(TellScreen(ai: ai([]))));
    await settle(tester);
    await tester.tap(find.text('Read 15 minutes, bench 80 for 8'));
    await settle(tester);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Read 15 minutes, bench 80 for 8',
    );
    expect(sent, isEmpty);
  });

  testWidgets('nothing is sent without agreeing, and the words stay', (
    tester,
  ) async {
    phone(tester);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(refit(TellScreen(ai: ai([]))));
    await settle(tester);
    await say(tester, 'I drank 500 ml');
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(sent, isEmpty);
    expect(find.text('I drank 500 ml'), findsOneWidget);
  });

  testWidgets('a failure keeps the words, and trying again works', (
    tester,
  ) async {
    phone(tester);
    final answers = ai([
      (502, {'error': 'failed'}),
      (200, _told(items: [_item('water', '500 ml', 500)])),
    ]);
    await tester.pumpWidget(refit(TellScreen(ai: answers)));
    await settle(tester);
    await say(tester, 'I drank 500 ml');
    expect(find.text('That didn’t work.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    for (var i = 0; i < 5; i++) {
      await settle(tester);
    }
    expect(sent.last['text'], 'I drank 500 ml');
    expect(find.text('Logged.'), findsOneWidget);
  });

  testWidgets('says so when it can’t hear', (tester) async {
    phone(tester);
    ears.able = false;
    await tester.pumpWidget(refit(const TellScreen()));
    await settle(tester);
    await tester.tap(button('Speak'));
    await settle(tester);
    expect(find.textContaining('I can’t hear you'), findsOneWidget);
  });

  testWidgets('the letter marks the numbers and is kept', (tester) async {
    phone(tester);
    String? kept;
    await tester.pumpWidget(
      refit(
        LetterScreen(
          numbers: const {'Habits (This week)': '82%'},
          worlds: const {'82%': World.done, '2%': World.water},
          onWritten: (letter) => kept = letter,
          ai: ai([
            (502, {'error': 'failed'}),
            (200, {'summary': 'You did 82% of it.\n\nRest well.'}),
          ]),
        ),
      ),
    );
    await settle(tester);
    expect(kept, isNull);
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await settle(tester);
    await settle(tester);
    expect(kept, startsWith('You did 82%'));
    final parts = tester.widgetList<MarkedText>(find.byType(MarkedText));
    expect(parts.map((p) => p.marks.length), [1, 0]);
    expect(parts.first.marks.single.fill, World.done.field);
  });
}
