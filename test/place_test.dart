import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/pet/pet_view.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/screens/place/burrow.dart';
import 'package:habit_game/screens/place/place_screen.dart';
import 'package:habit_game/screens/today/party_screen.dart';
import 'package:habit_game/screens/today/today_screen.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:provider/provider.dart';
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
  });

  final now = DateTime.now();
  final noon = DateTime(now.year, now.month, now.day, 12);

  Future<BuildContext> show(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(refit(screen));
    await settle(tester);
    return tester.element(find.byWidget(screen));
  }

  Future<void> change(WidgetTester tester, Future<void> Function() what) async {
    await tester.runAsync(what);
    await settle(tester);
  }

  testWidgets('the last habit opens the cards once, and Undo closes them', (
    tester,
  ) async {
    final context = await show(tester, TodayScreen(clock: () => noon));
    final habits = context.read<HabitProvider>();
    await change(tester, () async {
      await context.read<WaterProvider>().initialize();
      await context.read<FoodProvider>().load();
      await habits.addHabit('Reading', icon: 'book');
      await habits.addHabit('Walk', icon: 'walk');
    });
    final [reading, walk] = habits.habits;
    await change(tester, () => habits.setAmount(reading, habits.today, 1));
    expect(find.byType(PartyScreen), findsNothing);

    await change(tester, () => habits.setAmount(walk, habits.today, 1));
    expect(find.byType(PartyScreen), findsOneWidget);
    await settle(tester);
    await settle(tester);
    expect(find.text('Today is done.'), findsOneWidget);
    expect(find.text('Reading'), findsOneWidget);
    expect(find.text('Walk'), findsOneWidget);

    await change(tester, () => habits.setAmount(walk, habits.today, 0));
    expect(find.byType(PartyScreen), findsNothing);
    await change(tester, () => habits.setAmount(walk, habits.today, 1));
    expect(find.byType(PartyScreen), findsNothing);

    // Tapping him on Home leads to his place.
    await tester.tapAt(const Offset(290, 560));
    await settle(tester);
    expect(find.byType(PlaceScreen), findsOneWidget);
  });

  testWidgets('he is not among the cards of prayer', (tester) async {
    final context = await show(tester, const Scaffold());
    final habits = context.read<HabitProvider>();
    await change(tester, () async {
      await habits.addHabit('Quran', icon: 'quran');
      await habits.setAmount(habits.habits.single, habits.today, 1);
    });
    Navigator.push(context, PartyScreen.route());
    await settle(tester);
    expect(find.text('Quran'), findsOneWidget);
    expect(find.byType(PetView), findsNothing);

    await change(tester, () async {
      await habits.addHabit('Walk', icon: 'walk');
      await habits.setAmount(habits.habits.last, habits.today, 1);
    });
    if (!context.mounted) return;
    final hand = cardsOf(context, habits.today);
    expect(hand.sacred, isFalse);
    expect([for (final c in hand.cards) c.name], ['Walk']);
  });

  testWidgets('a room counts every day, and logs with Undo', (tester) async {
    final context = await show(tester, PlaceScreen(clock: () => noon));
    final habits = context.read<HabitProvider>();
    await change(tester, () async {
      await habits.addHabit('Reading', icon: 'book');
      for (final back in const [1, 2, 9]) {
        await habits.setAmount(
          habits.habits.single,
          addDays(habits.today, -back),
          1,
        );
      }
    });
    // Without a habit of prayer there is no room for it.
    expect(find.text('Worship'), findsNothing);
    await tester.tap(find.text('Books'));
    await settle(tester);
    expect(find.text('3 books'), findsOneWidget);
    await tester.tap(find.text('Yes, done'));
    await settle(tester);
    expect(find.text('4 books'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('3 books'), findsOneWidget);

    // Back leaves the room first.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('3 books'), findsNothing);
    expect(find.byType(PlaceScreen), findsOneWidget);
  });

  test('a day is done when nothing is left and something was done', () async {
    final habits = HabitProvider();
    await habits.initialize();
    expect(habits.isDayDone(habits.today), isFalse);
    await habits.saveHabit(
      Habit(
        id: 'a',
        name: 'Gym',
        sortOrder: 0,
        createdAt: now,
        weeklyTarget: 1,
      ),
    );
    await habits.saveHabit(
      Habit(id: 'b', name: 'Read', sortOrder: 1, createdAt: now),
    );
    await habits.setAmount(habits.habits.last, habits.today, 1);
    expect(habits.isDayDone(habits.today), isFalse);
    await habits.setAmount(habits.habits.first, habits.today, 1);
    expect(habits.isDayDone(habits.today), isTrue);
  });

  test('every way through the tunnel starts and ends in a room', () {
    for (final a in Room.values) {
      for (final b in Room.values) {
        final way = tunnel(a, b);
        expect(way.first, Offset(a.stand, a.floor - 2));
        expect(way.last, Offset(b.stand, b.floor - 2));
        final down = b.floor > a.floor;
        for (var i = 1; i < way.length; i++) {
          final d = way[i].dy - way[i - 1].dy;
          expect(down ? d >= 0 : d <= 0, isTrue, reason: '$a to $b: $way');
        }
      }
    }
  });
}
