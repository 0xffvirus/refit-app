import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:habit_game/main.dart';
import 'package:habit_game/models/user_profile.dart';
import 'package:habit_game/screens/settings/settings_sheets.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/people.dart';
import 'package:habit_game/services/usage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    Usage.instance = Usage();
    People.instance = People(
      endpoint: 'https://x',
      client: MockClient((_) async => http.Response('{}', 200)),
    );
  });
  tearDown(() => People.instance = People());

  const question = 'Help improve Dibs?';

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 667); // the smallest iPhone
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(refit(const MainShell()));
    await settle(tester);
  }

  for (final (press, answer) in [('Yes', true), ('No', false)]) {
    testWidgets('$press is asked for once', (tester) async {
      await start(tester);
      expect(find.text(question), findsOneWidget);
      await settle(tester); // it may still be sliding in
      await tester.ensureVisible(find.text(press));
      await tester.tap(find.text(press));
      await settle(tester);
      expect(await Usage.instance.allowed, answer);
      await start(tester);
      expect(find.text(question), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('closing it is a no', (tester) async {
    await start(tester);
    Navigator.pop(tester.element(find.text(question)));
    await settle(tester);
    expect(find.text(question), findsNothing);
    expect(await Usage.instance.allowed, false);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a child is not asked', (tester) async {
    await tester.runAsync(
      () => DatabaseService().updateUserProfile(UserProfile(age: 13)),
    );
    await start(tester);
    expect(find.text(question), findsNothing);
    expect(await Usage.instance.allowed, null);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it can be changed in the settings, in Arabic too', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(refit(const Scaffold(), language: 'ar'));
    await settle(tester);
    showUsageSheet(tester.element(find.byType(Scaffold)));
    await settle(tester);
    await tester.tap(find.text('عدّ ما أفتحه'));
    await settle(tester);
    expect(await Usage.instance.allowed, true);
    await tester.tap(find.text('عدّ ما أفتحه'));
    await settle(tester);
    expect(await Usage.instance.allowed, false);
    expect(tester.takeException(), isNull);
  });
}
