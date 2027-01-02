import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/habit.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/utils/habit_icons.dart';
import 'package:habit_game/utils/streak.dart';
import 'package:habit_game/utils/world.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final today = DateTime(2026, 12, 31); // Thursday

  Habit habit({
    String name = 'Read',
    String icon = 'book',
    int color = 3,
    int target = 1,
    int weekdays = Habit.everyDay,
    int weekly = 0,
  }) => Habit(
    id: 'h',
    name: name,
    icon: icon,
    color: color,
    target: target,
    weekdays: weekdays,
    weeklyTarget: weekly,
    sortOrder: 0,
    createdAt: DateTime(2026, 12, 22),
  );

  test('the longest run is kept after it breaks', () {
    final done = {
      for (var d = 1; d <= 5; d++) '2026-12-0$d',
      '2026-12-30',
      '2026-12-31',
    };
    expect(longestStreak(habit(), {}, today), 0);
    expect(longestStreak(habit(), done, today), 5);
    // Sunday, Tuesday, Thursday: the days between do not break it.
    final some = habit(weekdays: 1 | 1 << 2 | 1 << 4);
    expect(
      longestStreak(some, {'2026-12-20', '2026-12-22', '2026-12-24'}, today),
      3,
    );
    expect(
      longestStreak(habit(weekly: 2), {
        '2026-12-14', '2026-12-16', '2026-12-20', '2026-12-26', //
      }, today),
      2,
    );
  });

  test(
    'the last month starts with the habit, and today is not missed',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      SharedPreferences.setMockInitialValues({});
      await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
      final h = habit(target: 15);
      final provider = HabitProvider(clock: () => today);
      await DatabaseService().insertHabit(h);
      await provider.initialize();
      expect(provider.lastMonth(h), (done: 0, of: 9));

      await provider.setAmount(h, today, 5);
      expect(provider.progressOn(h, today), 5);
      expect(provider.lastMonth(h), (done: 0, of: 9));
      await provider.setAmount(h, today, 15);
      expect(provider.lastMonth(h), (done: 1, of: 10));
      await provider.setAmount(h, DateTime(2026, 12, 20), 15);
      expect(provider.lastMonth(h), (done: 2, of: 12));
    },
  );

  test('habits from before keep a picture and a colour', () {
    expect(habitArt('', 'Anything'), 'clipboard');
    expect(habitArt('swim', 'Swim'), 'glass');
    expect(habitArt('gone', 'Anything'), 'plant');
    expect(habitWorld(habit(color: 0, icon: 'gym')), World.move);
    expect(habitWorld(habit(color: 2, icon: 'walk')), World.wine);
    for (final p in habitPresets) {
      expect(habitWorlds, contains(p.color));
      expect(p.unit.isEmpty || habitUnits.containsKey(p.unit), isTrue);
    }
  });

  test('prayer is known by its name or its picture', () {
    expect(isPrayer('book', 'قرآن'), isTrue);
    expect(isPrayer('check', 'Pray on time'), isTrue);
    expect(isPrayer('mat', ''), isTrue);
    for (final name in [
      'Fajr on time', 'Tahajjud', 'Witr', "Qur'an", 'Adhkar', 'Azkar', //
      'Salat', 'Duha', 'أصلي الفجر', 'الوتر', 'سورة الكهف', 'ورد القرآن',
      'الورد', 'أذكار الصباح', 'الصلوات الخمس', 'استغفار',
    ]) {
      expect(isPrayer('check', name), isTrue, reason: name);
    }
    for (final name in [
      'Read', 'Gym', 'Salad', 'Surfing', 'Less stress', 'Call Aisha', //
      'تمارين الظهر', 'أقل توتر', 'العشاء مبكراً', 'شراء الورود', 'المشي',
      'وصلت مبكراً', 'صورة كل يوم',
    ]) {
      expect(isPrayer('check', name), isFalse, reason: name);
    }
    expect(habitArt('book', 'Quran'), 'stand');
  });
}
