import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/screens/food/add_food_screen.dart';
import 'package:habit_game/screens/plus/plus_screen.dart';
import 'package:habit_game/screens/settings/settings_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/plus_service.dart';
import 'package:habit_game/services/refit_ai.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

const _context = PresentedOfferingContext('default', null, null);
const _yearly = Package(
  r'$rc_annual',
  PackageType.annual,
  StoreProduct(
    'refit_plus_yearly',
    '',
    '',
    20,
    r'$20',
    'USD',
    pricePerMonthString: r'$1.66',
  ),
  _context,
);
const _monthly = Package(
  r'$rc_monthly',
  PackageType.monthly,
  StoreProduct('refit_plus_monthly', '', '', 4, r'$4', 'USD'),
  _context,
);
const _supporter = Package(
  'supporter',
  PackageType.custom,
  StoreProduct('refit_supporter', '', '', 5, r'$5', 'USD'),
  _context,
);

/// A store that sells both products without charging anyone.
class FakePlus extends PlusService {
  bool active = false;
  bool fails = false;
  int freeDays = 0;

  @override
  bool get available => true;
  @override
  bool get hasAi => true;
  @override
  bool get isActive => active;
  @override
  Uri get aiEndpoint => Uri.parse('https://example.com/refit-ai');
  @override
  Future<String> get userId async => 'user';
  @override
  Future<Offers> offers() async => (
    yearly: _yearly,
    monthly: _monthly,
    supporter: _supporter,
    freeDays: freeDays,
  );
  @override
  Future<bool> buy(Package package) async {
    if (fails) throw PlatformException(code: '2');
    active = package != _supporter;
    notifyListeners();
    return true;
  }
}

const _meal = {
  'found': true,
  'name': 'Kabsa',
  'calories': 700,
  'protein': 40,
  'carbs': 80,
  'fat': 22,
};

RefitAi _ai(int status, Object? body, [List<Object?>? sent]) => RefitAi(
  client: MockClient((request) async {
    sent?.add(jsonDecode(request.body));
    return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
  }),
);

Matcher _throws(AiProblem problem) =>
    throwsA(isA<AiException>().having((e) => e.problem, 'problem', problem));

void main() {
  late FakePlus plus;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    PlusService.instance = plus = FakePlus();
  });

  tearDown(() => PlusService.instance = PlusService());

  test('reads an estimate and sends only what it needs', () async {
    final sent = <Object?>[];
    final food = await _ai(
      200,
      _meal,
      sent,
    ).estimateMeal(text: 'kabsa', arabic: false);
    expect((food!.name, food.calories, food.fat), ('Kabsa', 700, 22));
    expect(sent.single, {
      'user': 'user',
      'kind': 'meal',
      'language': 'en',
      'text': 'kabsa',
    });
  });

  test('tells the problems apart', () async {
    Future<Object?> meal(int status, Object? body) =>
        _ai(status, body).estimateMeal(text: 'x', arabic: true);
    expect(await meal(200, {..._meal, 'found': false}), isNull);
    expect(meal(429, {'error': 'limit'}), _throws(AiProblem.limit));
    expect(meal(429, {'error': 'busy'}), _throws(AiProblem.busy));
    expect(meal(502, {'error': 'failed'}), _throws(AiProblem.failed));
    expect(meal(200, {'found': true}), _throws(AiProblem.failed));
    expect(meal(200, 'nonsense'), _throws(AiProblem.failed));
    expect(
      _ai(200, {'summary': ' '}).summarizeWeek({}, arabic: true),
      _throws(AiProblem.failed),
    );
  });

  testWidgets('nothing about payments shows without keys', (tester) async {
    PlusService.instance = PlusService();
    await tester.pumpWidget(refit(const SettingsScreen()));
    await settle(tester);
    expect(find.text('Calculators'), findsOneWidget);
    expect(find.text('Dibs Plus'), findsNothing);
    expect(find.text('Support the app once'), findsNothing);

    await tester.pumpWidget(refit(const AddFoodScreen()));
    await settle(tester);
    expect(find.text('Say or snap'), findsNothing);
  });

  testWidgets('subscribing shows the price, failures and the result', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(393, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(refit(const PlusScreen()));
    await settle(tester);
    expect(find.text(r'Plus, $20 a year'), findsOneWidget);
    expect(find.textContaining('The AI: 5 free tries.'), findsOneWidget);
    expect(find.text(r'That is $1.66 a month. You save 58%.'), findsOneWidget);

    plus.fails = true;
    await tester.tap(find.text(r'Plus, $20 a year'));
    await settle(tester);
    expect(find.textContaining('That did not finish'), findsOneWidget);
    expect(find.text(r'Plus, $20 a year'), findsOneWidget);

    plus.fails = false;
    // The message lies over the button.
    ScaffoldMessenger.of(
      tester.element(find.byType(ListView)),
    ).removeCurrentSnackBar();
    await settle(tester);
    await tester.tap(find.text(r'Plus, $20 a year'));
    await settle(tester);
    expect(find.text(r'Plus, $20 a year'), findsNothing);
    expect(find.text('Your subscription is active'), findsOneWidget);
    expect(find.text('Thank you. You keep it running.'), findsOneWidget);
  });

  testWidgets('the ID can be copied from About', (tester) async {
    Object? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') copied = call.arguments;
        return null;
      },
    );
    await tester.pumpWidget(refit(const SettingsScreen()));
    await settle(tester);
    await tester.ensureVisible(find.text('About'));
    await tester.tap(find.text('About'));
    await settle(tester);
    await tester.ensureVisible(find.text('Your ID'));
    await tester.tap(find.text('Your ID'));
    await settle(tester);
    expect(copied, {'text': 'user'});
    expect(find.text('Copied'), findsOneWidget);
  });

  testWidgets('Plus can be paid by the month', (tester) async {
    tester.view
      ..physicalSize = const Size(393, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(refit(const PlusScreen()));
    await settle(tester);
    await tester.tap(find.text('A month'));
    await settle(tester);
    await tester.tap(find.text(r'Plus, $4 a month'));
    await settle(tester);
    expect(find.text('Your subscription is active'), findsOneWidget);
  });

  testWidgets('a free week says what comes after it', (tester) async {
    tester.view
      ..physicalSize = const Size(393, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    plus.freeDays = 7;
    await tester.pumpWidget(refit(const PlusScreen(first: true)));
    await settle(tester);
    expect(find.text(r'Free for 7 days, then $20 a year'), findsOneWidget);
    await tester.tap(find.text('A month'));
    await settle(tester);
    expect(find.text(r'Plus, $4 a month'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
  });

  test('only a price of nothing is a free trial', () {
    IntroductoryPrice intro(double price, PeriodUnit unit, int n) =>
        IntroductoryPrice(price, '', '', 1, unit, n);
    expect(PlusService.freeDaysOf(null), 0);
    expect(PlusService.freeDaysOf(intro(0, PeriodUnit.week, 1)), 7);
    expect(PlusService.freeDaysOf(intro(0, PeriodUnit.day, 3)), 3);
    expect(PlusService.freeDaysOf(intro(1, PeriodUnit.week, 1)), 0);
  });

  testWidgets('a meal is only sent after agreeing', (tester) async {
    await tester.pumpWidget(refit(const AddFoodScreen()));
    await settle(tester);
    await tester.tap(find.text('Say or snap'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'kabsa');
    await tester.pump();

    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response(jsonEncode(_meal), 200);
    });
    await http.runWithClient(() async {
      await tester.tap(find.text('Estimate'));
      await settle(tester);
      expect(find.text('This leaves your phone'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(requests, 0);

      await tester.tap(find.text('Estimate'));
      await settle(tester);
      await tester.tap(find.text('Agree'));
      await settle(tester);
    }, () => client);
    expect(requests, 1);

    // The estimate is opened for checking, not saved.
    expect(find.text('A rough estimate. Check it before saving.'), findsOne);
    expect(find.widgetWithText(TextFormField, 'Kabsa'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '700'), findsOneWidget);
  });
}
