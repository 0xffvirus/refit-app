import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/fasting_service.dart';
import 'package:habit_game/services/reminder_schedule.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:habit_game/utils/sun_times.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // Published by api.aladhan.com for the same places and angles, as UTC.
  final published = [
    ('riyadh', DateTime(2027, 2, 8), '02:12', '14:43'),
    ('jeddah', DateTime(2027, 2, 20), '02:34', '15:23'),
    ('cairo', DateTime(2027, 2, 8), '03:13', '15:38'),
    ('casablanca', DateTime(2027, 6, 1), '03:34', '19:35'),
    ('london', DateTime(2027, 2, 8), '05:34', '17:02'),
    ('jakarta', DateTime(2027, 3, 1), '21:40', '11:12'),
    ('riyadh', DateTime(2027, 7, 15), '00:44', '15:45'),
  ];

  int minuteOfDay(String hhmm) {
    final [h, m] = hhmm.split(':').map(int.parse).toList();
    return h * 60 + m;
  }

  for (final (id, date, fajr, maghrib) in published) {
    test('times for $id match the published ones', () {
      final city = fastingCities.firstWhere((c) => c.id == id);
      final times = sunTimes(
        date,
        latitude: city.latitude,
        longitude: city.longitude,
        fajrAngle: city.fajrAngle,
      );
      for (final (actual, expected) in [
        (times.fajr, fajr),
        (times.maghrib, maghrib),
      ]) {
        final utc = actual.toUtc();
        expect(
          utc.hour * 60 + utc.minute,
          closeTo(minuteOfDay(expected), 1),
          reason: '$actual',
        );
      }
    });
  }

  test('dawn has an answer where the sky never gets dark', () {
    final times = sunTimes(
      DateTime(2027, 6, 21),
      latitude: 59.9,
      longitude: 10.7,
      fajrAngle: 18,
    );
    expect(times.fajr.isBefore(times.maghrib), isTrue);
  });

  group('fasting mode', () {
    late FastingService fasting;
    final day = DateTime(2027, 2, 10);
    late DateTime dawn, sunset, nextDawn;

    setUp(() {
      fasting = FastingService()..weekdays = 127;
      dawn = fasting.timesFor(day).suhoorEnds;
      sunset = fasting.timesFor(day).iftar;
      nextDawn = fasting.timesFor(DateTime(2027, 2, 11)).suhoorEnds;
    });

    test('moves from fasting to eating to fasting', () {
      const minute = Duration(minutes: 1);
      expect(fasting.phaseAt(dawn.add(minute))!.fasting, isTrue);
      expect(fasting.phaseAt(dawn.add(minute))!.to, sunset);
      expect(fasting.phaseAt(sunset)!.fasting, isFalse);
      expect(fasting.phaseAt(sunset)!.to, nextDawn);
      expect(fasting.phaseAt(nextDawn.subtract(minute))!.from, sunset);
    });

    test('the night after a fast belongs to that day', () {
      expect(fasting.dayOf(nextDawn.subtract(const Duration(minutes: 1))), day);
      expect(fasting.dayOf(nextDawn), DateTime(2027, 2, 11));
      expect(fasting.nextDayStart(sunset), nextDawn);
    });

    test('Mondays and Thursdays only', () {
      fasting.weekdays = 1 << 1 | 1 << 4;
      expect(fasting.isFastDay(DateTime(2027, 2, 8)), isTrue); // Monday
      expect(fasting.isFastDay(DateTime(2027, 2, 9)), isFalse);
      expect(fasting.phaseAt(DateTime(2027, 2, 9, 12)), isNull);
      expect(fasting.nextDayStart(DateTime(2027, 2, 9, 12)), day);
    });

    test('water reminders never fall inside a fast', () {
      final reminders = upcomingReminders(
        dawn.add(const Duration(hours: 2)),
        timesFor: fasting.drinkTimes,
      );
      expect(reminders, isNotEmpty);
      for (final r in reminders) {
        expect(fasting.phaseAt(r.time)!.fasting, isFalse, reason: '${r.time}');
      }
      expect({for (final r in reminders) r.id}, hasLength(reminders.length));
    });

    test('changes nothing when off', () {
      fasting.weekdays = 0;
      final late = DateTime(2027, 2, 11, 2);
      expect(fasting.dayOf(late), DateTime(2027, 2, 11));
      expect(fasting.nextDayStart(late), DateTime(2027, 2, 12));
      expect(fasting.phaseAt(sunset), isNull);
      expect(fasting.drinkTimes(day), isNull);
    });
  });

  test('Ramadan 1448 is announced shortly before it starts', () {
    expect(FastingService.ramadanIsNear(DateTime(2027, 1, 10)), isFalse);
    expect(FastingService.ramadanIsNear(DateTime(2027, 2, 5)), isTrue);
    expect(FastingService.ramadanIsNear(DateTime(2027, 2, 20)), isTrue);
    expect(FastingService.ramadanIsNear(DateTime(2027, 3, 15)), isFalse);
  });

  group('the days', () {
    late FastingService fasting;
    final twelfth = DateTime(2027, 2, 19);

    setUp(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      SharedPreferences.setMockInitialValues({});
      await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
      fasting = FastingService()..ramadan = true;
    });

    test('Ramadan moves with the moon that was seen', () {
      expect(fasting.ramadanDay(twelfth), 12);
      expect(fasting.ramadanStart(twelfth), DateTime(2027, 2, 8));
      expect(fasting.ramadanStart(DateTime(2027)), DateTime(2027, 2, 8));
      fasting.moonShift = 1;
      expect(fasting.ramadanDay(twelfth), 11);
      expect(fasting.ramadanStart(twelfth), DateTime(2027, 2, 9));
      expect(fasting.isFastDay(DateTime(2027, 2, 8)), isFalse);
    });

    test('no plan reaches the days of Eid', () {
      fasting.weekdays = 127;
      var eid = DateTime(2027, 2, 8);
      while (fasting.ramadanDay(eid) != null) {
        eid = addDays(eid, 1);
      }
      expect(fasting.isFastDay(eid), isFalse);
      expect(fasting.isFastDay(addDays(eid, 1)), isTrue);
    });

    test('the white days are three in a lunar month', () {
      fasting
        ..ramadan = false
        ..whiteDays = true;
      final month = [
        for (var i = 0; i < 29; i++) addDays(DateTime(2027, 4, 1), i),
      ].where(fasting.isFastDay).toList();
      expect(month, hasLength(3));
      expect(month.last, addDays(month.first, 2));
    });

    test('a day not fasted is owed, made up, and can be undone', () async {
      final undo = await fasting.setFasting(twelfth, false);
      expect(fasting.isFastDay(twelfth), isFalse);
      expect(fasting.daysOwed, 1);
      await undo();
      expect(fasting.isFastDay(twelfth), isTrue);
      expect(fasting.daysOwed, 0);

      await fasting.setFasting(twelfth, false);
      await fasting.addOwed(twelfth);
      expect(fasting.daysOwed, 2);
      final back = await fasting.makeUpOne();
      expect(fasting.daysOwed, 1);
      await back!();
      expect(fasting.daysOwed, 2);
      expect(await DatabaseService().fetchFastingDays(), {
        '2027-02-18': 'missed',
        '2027-02-19': 'missed',
      });
    });

    test('a day that was not of Ramadan is not owed', () async {
      fasting.weekdays = 127;
      await fasting.setFasting(DateTime(2027, 5, 5), false);
      expect(fasting.isFastDay(DateTime(2027, 5, 5)), isFalse);
      expect(fasting.daysOwed, 0);
    });

    test('old settings keep their meaning', () async {
      SharedPreferences.setMockInitialValues({
        'fasting_enabled': true,
        'fasting_weekdays': 18,
      });
      await fasting.load();
      expect((fasting.ramadan, fasting.weekdays), (true, 18));
      SharedPreferences.setMockInitialValues({
        'fasting_enabled': false,
        'fasting_weekdays': 127,
      });
      await fasting.load();
      expect(fasting.enabled, isFalse);
      await fasting.change(() => fasting.whiteDays = true);
      await fasting.load();
      expect((fasting.ramadan, fasting.whiteDays), (false, true));
    });

    test('reminders are off until asked for, and never in the past', () {
      final noon = twelfth.add(const Duration(hours: 12));
      expect(fasting.reminders(noon), isEmpty);
      fasting
        ..warnBefore = 30
        ..iftarReminder = true;
      final all = fasting.reminders(noon);
      expect(all.length, fastReminderDays * 2 - 1);
      expect(all.every((r) => r.time.isAfter(noon)), isTrue);
      expect(
        all.map((r) => r.id).toSet().difference({...fastReminderIds}),
        isEmpty,
      );
      expect(all.map((r) => r.id).toSet(), hasLength(all.length));
    });
  });
}
