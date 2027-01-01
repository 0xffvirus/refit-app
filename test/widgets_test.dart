import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/l10n/app_localizations.dart';
import 'package:habit_game/models/food_entry.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/screens/food/food_sheets.dart';
import 'package:habit_game/widgets/ui.dart';
import 'package:habit_game/screens/habit_tracker/habit_grid_screen.dart';
import 'package:habit_game/services/app_lock_service.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/tutorial_service.dart';
import 'package:habit_game/widgets/app_lock_gate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeLock extends AppLockService {
  bool answer = true;
  bool supported = true;
  int prompts = 0;

  @override
  bool get isEnabled => true;

  @override
  Future<bool> canAuthenticate() async => supported;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return answer;
  }
}

Widget _app(Widget home, {TransitionBuilder? builder}) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  builder: builder,
  home: home,
);

void _leave(WidgetTester tester) {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

void _return(WidgetTester tester) {
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('app lock', () {
    late _FakeLock lock;
    late DateTime now;

    setUp(() {
      lock = _FakeLock();
      now = DateTime(2026, 12, 31, 12);
    });

    Widget app() => _app(
      const Scaffold(body: Text('secret')),
      builder: (_, child) =>
          AppLockGate(lock: lock, clock: () => now, child: child!),
    );

    testWidgets('starts hidden and opens after unlocking', (tester) async {
      lock.answer = false;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsNothing);

      lock.answer = true;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsOneWidget);
    });

    testWidgets('locks again only after a longer absence', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(lock.prompts, 1);

      _leave(tester);
      await tester.pump();
      _return(tester);
      now = now.add(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsOneWidget);
      expect(lock.prompts, 1);

      lock.answer = false;
      _leave(tester);
      now = now.add(const Duration(minutes: 5));
      _return(tester);
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsNothing);
      expect(lock.prompts, 2);

      // The cancelled prompt hands focus back; it must not reopen by itself.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(lock.prompts, 2);
      expect(find.text('secret'), findsNothing);
    });

    testWidgets('covers the app switcher', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('secret'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('secret'), findsOneWidget);
    });

    testWidgets('does not trap people whose phone has no screen lock', (
      tester,
    ) async {
      lock.supported = false;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsOneWidget);
    });
  });

  testWidgets('habits move to today when the app returns on a new day', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_habits_seen': true});
    await TutorialService.instance.reload();
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    var now = DateTime(2026, 12, 31, 23, 50);
    final provider = HabitProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: _app(HabitGridScreen(clock: () => now)),
      ),
    );
    await tester.pump();
    expect(find.text('Today'), findsOneWidget);

    _leave(tester);
    now = DateTime(2027, 1, 1, 8);
    _return(tester);
    await tester.pump();
    expect(find.text('Today'), findsOneWidget);
    expect((provider.selectedYear, provider.selectedMonth), (2027, 1));
  });

  testWidgets('unreadable food amounts show an error and are not saved', (
    tester,
  ) async {
    Food? result;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await showSheet<Food>(context, const FoodFormSheet()),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.pump(); // strings load after the first frame
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Soup');
    await tester.enterText(find.byType(TextFormField).at(1), '1.2.3');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid number'), findsOneWidget);
    expect(result, isNull);

    await tester.enterText(find.byType(TextFormField).at(1), '٢٥٠');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(result?.calories, 250);
  });
}
