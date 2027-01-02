import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/dates.dart';
import '../utils/sun_times.dart';
import '../utils/undo.dart';
import 'database_service.dart';
import 'parts.dart';
import 'reminder_schedule.dart';

typedef City = ({
  String id,
  String ar,
  String en,
  double latitude,
  double longitude,
  double fajrAngle,
});

/// Angles follow each country's usual authority. People can nudge the result
/// by minutes to match their mosque.
const List<City> fastingCities = [
  (
    id: 'riyadh',
    ar: 'الرياض',
    en: 'Riyadh',
    latitude: 24.7136,
    longitude: 46.6753,
    fajrAngle: 18.5,
  ),
  (
    id: 'jeddah',
    ar: 'جدة',
    en: 'Jeddah',
    latitude: 21.4858,
    longitude: 39.1925,
    fajrAngle: 18.5,
  ),
  (
    id: 'makkah',
    ar: 'مكة المكرمة',
    en: 'Makkah',
    latitude: 21.3891,
    longitude: 39.8579,
    fajrAngle: 18.5,
  ),
  (
    id: 'madinah',
    ar: 'المدينة المنورة',
    en: 'Madinah',
    latitude: 24.5247,
    longitude: 39.5692,
    fajrAngle: 18.5,
  ),
  (
    id: 'dammam',
    ar: 'الدمام',
    en: 'Dammam',
    latitude: 26.4207,
    longitude: 50.0888,
    fajrAngle: 18.5,
  ),
  (
    id: 'buraydah',
    ar: 'بريدة',
    en: 'Buraydah',
    latitude: 26.3260,
    longitude: 43.9750,
    fajrAngle: 18.5,
  ),
  (
    id: 'abha',
    ar: 'أبها',
    en: 'Abha',
    latitude: 18.2164,
    longitude: 42.5053,
    fajrAngle: 18.5,
  ),
  (
    id: 'tabuk',
    ar: 'تبوك',
    en: 'Tabuk',
    latitude: 28.3838,
    longitude: 36.5550,
    fajrAngle: 18.5,
  ),
  (
    id: 'dubai',
    ar: 'دبي',
    en: 'Dubai',
    latitude: 25.2048,
    longitude: 55.2708,
    fajrAngle: 18.2,
  ),
  (
    id: 'abudhabi',
    ar: 'أبوظبي',
    en: 'Abu Dhabi',
    latitude: 24.4539,
    longitude: 54.3773,
    fajrAngle: 18.2,
  ),
  (
    id: 'doha',
    ar: 'الدوحة',
    en: 'Doha',
    latitude: 25.2854,
    longitude: 51.5310,
    fajrAngle: 18,
  ),
  (
    id: 'kuwait',
    ar: 'الكويت',
    en: 'Kuwait City',
    latitude: 29.3759,
    longitude: 47.9774,
    fajrAngle: 18,
  ),
  (
    id: 'manama',
    ar: 'المنامة',
    en: 'Manama',
    latitude: 26.2285,
    longitude: 50.5860,
    fajrAngle: 18,
  ),
  (
    id: 'muscat',
    ar: 'مسقط',
    en: 'Muscat',
    latitude: 23.5880,
    longitude: 58.3829,
    fajrAngle: 18.2,
  ),
  (
    id: 'sanaa',
    ar: 'صنعاء',
    en: 'Sanaa',
    latitude: 15.3694,
    longitude: 44.1910,
    fajrAngle: 18.5,
  ),
  (
    id: 'baghdad',
    ar: 'بغداد',
    en: 'Baghdad',
    latitude: 33.3152,
    longitude: 44.3661,
    fajrAngle: 18,
  ),
  (
    id: 'amman',
    ar: 'عمّان',
    en: 'Amman',
    latitude: 31.9539,
    longitude: 35.9106,
    fajrAngle: 18,
  ),
  (
    id: 'jerusalem',
    ar: 'القدس',
    en: 'Jerusalem',
    latitude: 31.7683,
    longitude: 35.2137,
    fajrAngle: 18,
  ),
  (
    id: 'gaza',
    ar: 'غزة',
    en: 'Gaza',
    latitude: 31.5017,
    longitude: 34.4668,
    fajrAngle: 18,
  ),
  (
    id: 'beirut',
    ar: 'بيروت',
    en: 'Beirut',
    latitude: 33.8938,
    longitude: 35.5018,
    fajrAngle: 18,
  ),
  (
    id: 'damascus',
    ar: 'دمشق',
    en: 'Damascus',
    latitude: 33.5138,
    longitude: 36.2765,
    fajrAngle: 18,
  ),
  (
    id: 'cairo',
    ar: 'القاهرة',
    en: 'Cairo',
    latitude: 30.0444,
    longitude: 31.2357,
    fajrAngle: 19.5,
  ),
  (
    id: 'alexandria',
    ar: 'الإسكندرية',
    en: 'Alexandria',
    latitude: 31.2001,
    longitude: 29.9187,
    fajrAngle: 19.5,
  ),
  (
    id: 'khartoum',
    ar: 'الخرطوم',
    en: 'Khartoum',
    latitude: 15.5007,
    longitude: 32.5599,
    fajrAngle: 18.5,
  ),
  (
    id: 'tripoli',
    ar: 'طرابلس',
    en: 'Tripoli',
    latitude: 32.8872,
    longitude: 13.1913,
    fajrAngle: 18,
  ),
  (
    id: 'tunis',
    ar: 'تونس',
    en: 'Tunis',
    latitude: 36.8065,
    longitude: 10.1815,
    fajrAngle: 18,
  ),
  (
    id: 'algiers',
    ar: 'الجزائر',
    en: 'Algiers',
    latitude: 36.7538,
    longitude: 3.0588,
    fajrAngle: 18,
  ),
  (
    id: 'casablanca',
    ar: 'الدار البيضاء',
    en: 'Casablanca',
    latitude: 33.5731,
    longitude: -7.5898,
    fajrAngle: 19,
  ),
  (
    id: 'istanbul',
    ar: 'إسطنبول',
    en: 'Istanbul',
    latitude: 41.0082,
    longitude: 28.9784,
    fajrAngle: 18,
  ),
  (
    id: 'london',
    ar: 'لندن',
    en: 'London',
    latitude: 51.5074,
    longitude: -0.1278,
    fajrAngle: 18,
  ),
  (
    id: 'paris',
    ar: 'باريس',
    en: 'Paris',
    latitude: 48.8566,
    longitude: 2.3522,
    fajrAngle: 18,
  ),
  (
    id: 'berlin',
    ar: 'برلين',
    en: 'Berlin',
    latitude: 52.5200,
    longitude: 13.4050,
    fajrAngle: 18,
  ),
  (
    id: 'newyork',
    ar: 'نيويورك',
    en: 'New York',
    latitude: 40.7128,
    longitude: -74.0060,
    fajrAngle: 15,
  ),
  (
    id: 'kualalumpur',
    ar: 'كوالالمبور',
    en: 'Kuala Lumpur',
    latitude: 3.1390,
    longitude: 101.6869,
    fajrAngle: 20,
  ),
  (
    id: 'jakarta',
    ar: 'جاكرتا',
    en: 'Jakarta',
    latitude: -6.2088,
    longitude: 106.8456,
    fajrAngle: 20,
  ),
];

/// A stretch of fasting, or the hours between two fasts when eating is
/// allowed.
typedef FastPhase = ({bool fasting, DateTime from, DateTime to});

/// Fasting mode: which days are fasted and when each fast starts and ends.
class FastingService extends ChangeNotifier {
  static final FastingService instance = FastingService();

  City city = fastingCities.first;

  /// The whole month, as soon as it starts.
  bool ramadan = false;

  /// Other days, one bit per weekday, Sunday first.
  int weekdays = 0;

  /// The 13th, 14th and 15th of each lunar month.
  bool whiteDays = false;

  /// How many days later the month was seen than it was calculated.
  ///
  /// shortcut: stays for the next months as well, reset it once a year when
  /// people still notice.
  int moonShift = 0;
  int fajrOffset = 0;
  int iftarOffset = 0;

  /// Minutes before the fast starts that a reminder comes. Null is off.
  int? warnBefore;
  bool iftarReminder = false;

  /// The days that are not as planned, as in
  /// [DatabaseService.fetchFastingDays].
  Map<String, String> days = const {};

  /// Hidden, no day is fasted, and the settings wait for it to come back.
  bool get _shown => Parts.instance.shows(AppPart.fasting);

  bool get enabled => _shown && (ramadan || whiteDays || weekdays != 0);
  int get daysOwed => days.values.where((s) => s == 'missed').length;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('fasting_city');
    city = fastingCities.firstWhere(
      (c) => c.id == id,
      orElse: () => fastingCities.first,
    );
    // Before there was a switch for Ramadan, one turned everything on.
    final old = prefs.getBool('fasting_enabled');
    ramadan = prefs.getBool('fasting_ramadan') ?? old ?? false;
    weekdays = old == false ? 0 : prefs.getInt('fasting_weekdays') ?? 0;
    whiteDays = prefs.getBool('fasting_white_days') ?? false;
    moonShift = prefs.getInt('fasting_moon_shift') ?? 0;
    fajrOffset = prefs.getInt('fasting_fajr_offset') ?? 0;
    iftarOffset = prefs.getInt('fasting_iftar_offset') ?? 0;
    warnBefore = prefs.getInt('fasting_warn_before');
    iftarReminder = prefs.getBool('fasting_iftar_reminder') ?? false;
    try {
      days = await DatabaseService().fetchFastingDays();
    } catch (e) {
      // The app says so itself when the database can't be opened.
      debugPrint('Fasting days not loaded: $e');
    }
    notifyListeners();
  }

  /// Changes settings and keeps them.
  Future<void> change(VoidCallback set) async {
    set();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('fasting_enabled');
    await prefs.setString('fasting_city', city.id);
    await prefs.setBool('fasting_ramadan', ramadan);
    await prefs.setInt('fasting_weekdays', weekdays);
    await prefs.setBool('fasting_white_days', whiteDays);
    await prefs.setInt('fasting_moon_shift', moonShift);
    await prefs.setInt('fasting_fajr_offset', fajrOffset);
    await prefs.setInt('fasting_iftar_offset', iftarOffset);
    final warn = warnBefore;
    warn == null
        ? await prefs.remove('fasting_warn_before')
        : await prefs.setInt('fasting_warn_before', warn);
    await prefs.setBool('fasting_iftar_reminder', iftarReminder);
  }

  // ── Days ──

  (int month, int day) _hijri(DateTime date) =>
      approximateHijri(addDays(date, -moonShift));

  /// Which day of Ramadan [date] is, or null outside it.
  int? ramadanDay(DateTime date) => switch (_hijri(date)) {
    (9, final day) => day,
    _ => null,
  };

  /// The first day of the Ramadan around or after [date].
  DateTime ramadanStart(DateTime date) {
    if (ramadanDay(date) case final day?) return addDays(date, 1 - day);
    var start = addDays(date, 1);
    while (ramadanDay(start) == null) {
      start = addDays(start, 1);
    }
    return start;
  }

  bool _planned(DateTime date) {
    final (month, day) = _hijri(date);
    if (month == 9 && ramadan) return true;
    // The days of Eid are not fasted.
    if (month == 10 && day == 1) return false;
    if (month == 12 && day >= 10 && day <= 13) return false;
    return weekdays & (1 << (date.weekday % 7)) != 0 ||
        whiteDays && day >= 13 && day <= 15;
  }

  bool isFastDay(DateTime date) => switch (days[dateKey(date)]) {
    _ when !_shown => false,
    'fasted' => true,
    'missed' || 'made_up' || 'skipped' => false,
    _ => _planned(date),
  };

  Future<void> _mark(String date, String? status) async {
    await DatabaseService().setFastingDay(date, status);
    days = {...days}..remove(date);
    if (status != null) days[date] = status;
    notifyListeners();
  }

  /// Fasting on [date] after all, or not. A day of Ramadan that is not fasted
  /// is one to make up.
  Future<Undo> setFasting(DateTime date, bool fasting) async {
    final key = dateKey(date);
    final was = days[key];
    await _mark(
      key,
      fasting == _planned(date)
          ? null
          : fasting
          ? 'fasted'
          : ramadanDay(date) != null
          ? 'missed'
          : 'skipped',
    );
    return () => _mark(key, was);
  }

  /// One more day to make up. Nobody is asked which: it goes on the latest day
  /// of Ramadan that has nothing yet.
  Future<Undo> addOwed(DateTime now) async {
    var date = addDays(now, -1);
    while (ramadanDay(date) == null || days.containsKey(dateKey(date))) {
      date = addDays(date, -1);
    }
    final key = dateKey(date);
    await _mark(key, 'missed');
    return () => _mark(key, null);
  }

  Future<Undo?> makeUpOne() async {
    final owed = [
      for (final MapEntry(:key, :value) in days.entries)
        if (value == 'missed') key,
    ]..sort();
    if (owed.isEmpty) return null;
    await _mark(owed.first, 'made_up');
    return () => _mark(owed.first, 'missed');
  }

  ({DateTime suhoorEnds, DateTime iftar}) timesFor(
    DateTime date, {
    City? city,
  }) {
    city ??= this.city;
    final sun = sunTimes(
      date,
      latitude: city.latitude,
      longitude: city.longitude,
      fajrAngle: city.fajrAngle,
    );
    return (
      suhoorEnds: sun.fajr.add(Duration(minutes: fajrOffset)),
      iftar: sun.maghrib.add(Duration(minutes: iftarOffset)),
    );
  }

  /// The day something logged at [now] belongs to. After a fast, food and
  /// water still count to that day until the next dawn.
  DateTime dayOf(DateTime now) {
    final today = addDays(now, 0);
    final yesterday = addDays(now, -1);
    return isFastDay(yesterday) && now.isBefore(timesFor(today).suhoorEnds)
        ? yesterday
        : today;
  }

  /// When the day of [now] began.
  DateTime dayStart(DateTime now) {
    final day = dayOf(now);
    return isFastDay(addDays(day, -1)) ? timesFor(day).suhoorEnds : day;
  }

  /// When [dayOf] next changes.
  DateTime nextDayStart(DateTime now) {
    final day = dayOf(now);
    final next = addDays(day, 1);
    return isFastDay(day) ? timesFor(next).suhoorEnds : next;
  }

  /// What is happening at [now], or null when no fast is near.
  FastPhase? phaseAt(DateTime now) {
    final today = addDays(now, 0);
    if (isFastDay(today)) {
      final t = timesFor(today);
      if (now.isBefore(t.suhoorEnds)) {
        return (
          fasting: false,
          from: isFastDay(addDays(today, -1))
              ? timesFor(addDays(today, -1)).iftar
              : today,
          to: t.suhoorEnds,
        );
      }
      if (now.isBefore(t.iftar)) {
        return (fasting: true, from: t.suhoorEnds, to: t.iftar);
      }
      final tomorrow = addDays(today, 1);
      if (isFastDay(tomorrow)) {
        return (
          fasting: false,
          from: t.iftar,
          to: timesFor(tomorrow).suhoorEnds,
        );
      }
    }
    return null;
  }

  /// Water reminder times for a day that is fasted: through the evening, and
  /// once before the next fast. Null on other days.
  List<DateTime>? drinkTimes(DateTime date) {
    if (!isFastDay(date)) return null;
    final iftar = timesFor(date).iftar;
    return [
      for (final minutes in [30, 90, 150, 210, 270])
        iftar.add(Duration(minutes: minutes)),
      // Nobody is woken when there is no fast to get up for.
      if (isFastDay(addDays(date, 1)))
        timesFor(
          addDays(date, 1),
        ).suhoorEnds.subtract(const Duration(minutes: 45)),
    ];
  }

  /// The coming reminders before a fast starts and at its end.
  List<FastReminder> reminders(DateTime now) => [
    for (var i = 0; i < fastReminderDays; i++)
      if (addDays(now, i) case final date when isFastDay(date))
        for (final (end, time) in [
          if (warnBefore case final minutes?)
            (
              false,
              timesFor(date).suhoorEnds.subtract(Duration(minutes: minutes)),
            ),
          if (iftarReminder) (true, timesFor(date).iftar),
        ])
          if (time.isAfter(now))
            (
              id: fastReminderIds[i * 2 + (end ? 1 : 0)],
              iftar: end,
              time: time,
              until: end ? time : timesFor(date).suhoorEnds,
            ),
  ];

  /// True from about ten days before Ramadan until it ends.
  static bool ramadanIsNear(DateTime date) {
    final (month, day) = approximateHijri(date);
    return month == 9 || (month == 8 && day >= 20);
  }
}
