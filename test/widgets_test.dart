import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:habit_game/l10n/app_localizations.dart';
import 'package:habit_game/models/fitness_week.dart';
import 'package:habit_game/providers/fitness_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/screens/fitness_tracker/nutrition_tab.dart';
import 'package:habit_game/screens/habit_tracker/habit_grid_screen.dart';
import 'package:habit_game/services/app_lock_service.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/tutorial_service.dart';
import 'package:habit_game/utils/app_theme.dart';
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
    GoogleFonts.config.allowRuntimeFetching = false;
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
    final day = DateTime(2026, 9, 27);
    final week = FitnessWeek(
      id: 'w',
      startDate: day,
      endDate: day.add(const Duration(days: 6)),
      createdAt: day,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => FitnessProvider(),
        child: _app(Scaffold(body: NutritionTab(week: week))),
      ),
    );
    await tester.pump();
    await tester.scrollUntilVisible(find.byIcon(Icons.add_rounded).first, 200);
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '1.2.3');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid number'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('both themes find their fonts in the app', (tester) async {
    await tester.runAsync(() async {
      for (final isArabic in [true, false]) {
        AppTheme.dark(isArabic: isArabic);
        await GoogleFonts.pendingFonts();
      }
    });
    final files = (await AssetManifest.loadFromAssetBundle(
      rootBundle,
    )).listAssets().where((a) => a.startsWith('assets/google_fonts/'));
    expect(files, hasLength(8));
  });
}
