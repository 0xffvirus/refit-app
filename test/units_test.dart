import 'dart:ui';
import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/l10n/app_localizations.dart';
import 'package:habit_game/providers/locale_provider.dart';
import 'package:habit_game/screens/settings/calculators.dart';
import 'package:habit_game/screens/settings/settings_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/utils/exercises.dart';
import 'package:habit_game/utils/units.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
  });
  tearDown(() => usUnits = false);

  test('pounds are kept as kilos and come back the same', () {
    usUnits = true;
    for (var lb = 2.5; lb < 900; lb += 2.5) {
      expect(massShown(massStored(lb)), lb);
      // So that the same lift twice is not a new best.
      expect(massStored(massShown(massStored(lb))), massStored(lb));
    }
    expect(kilos(massStored(225)), '225');
    expect(kilos(100), '220.5');
    expect(lengthOf(104), '40.9');
    expect(lengthOf(lengthStored(38.25)), '38.25');
  });

  test('a bar is loaded with the plates of its gym', () {
    expect(platesFor(100, 20), [25, 15]);
    usUnits = true;
    expect(platesFor(massStored(225), bars.first).map(kilos), ['45', '45']);
    expect(platesFor(massStored(185), bars.first).map(kilos), ['45', '25']);
    expect(Load.bar.first, 45);
    expect(Load.time.step, 5);
  });

  test('steps are kept, and a weight in kilos lands on one of the gym', () {
    expect(stepped(101, 2.5), 103.5);
    usUnits = true;
    expect(stepped(12, 5), 17);
    expect(stepped(222.5, -5), 217.5);
    expect(stepped(massShown(100), 5), 225);
  });

  test('a height is said in feet', () {
    final en = AppLocalizations(const Locale('en'));
    expect(en.height(178), '178 cm');
    usUnits = true;
    expect(en.height(178), '5 ft 10 in');
    expect(en.height(182.8), '6 ft 0 in');
    expect(AppLocalizations(const Locale('ar')).kg, 'رطل');
  });

  testWidgets('changing it changes what is open already', (tester) async {
    await tester.pumpWidget(refit(const Scaffold(body: SettingsScreen())));
    await settle(tester);
    expect(find.text('Kilos, centimetres'), findsOneWidget);
    final context = tester.element(find.byType(SettingsScreen));
    await tester.runAsync(
      () => context.read<LocaleProvider>().setUsUnits(true),
    );
    await settle(tester);
    expect(find.text('Pounds, feet'), findsOneWidget);
    final saved = await SharedPreferences.getInstance();
    expect(saved.getBool('us_units'), true);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('every calculator works in pounds, $language', (tester) async {
      usUnits = true;
      for (final calc in Calc.values) {
        await tester.pumpWidget(refit(CalcScreen(calc), language: language));
        await settle(tester);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
