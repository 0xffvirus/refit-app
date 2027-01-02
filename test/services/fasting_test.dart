import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/services/fasting_service.dart';
import 'package:habit_game/services/reminder_schedule.dart';
import 'package:habit_game/utils/sun_times.dart';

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
      fasting = FastingService()..enabled = true;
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
      fasting.enabled = false;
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
}
