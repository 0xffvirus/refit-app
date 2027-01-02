import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/locale_provider.dart';
import '../screens/settings/settings_sheets.dart' show appVersion;
import '../utils/dates.dart';
import 'database_service.dart';
import 'people.dart';

/// The parts of the app that are counted. The server knows the same names,
/// see supabase/functions/dibs-people/shapes.ts, and privacy_policy.md says
/// what they are.
///
/// Never add what says something about a faith or about health: fasting,
/// prayer, mood, sleep, weight or body.
enum Used {
  app,
  food,
  workout,
  progress,
  addWater,
  addFood,
  addHabit,
  addWorkout,
  tell,
  meal,
  letter,
  recipes,
  coach,
  place,
  plus,
  backup,
}

/// How often the parts of the app are used, from people who said yes to that.
/// Before a yes nothing is counted, and a no erases what was sent.
class Usage {
  Usage({this.clock = DateTime.now});

  static Usage instance = Usage();

  static const _answerName = 'usage_allowed';

  /// Made for this only, so that the counts can't be matched to a coach's
  /// name or to a purchase.
  static const _keyName = 'usage_key';

  /// The counts of today, and of days that are not sent yet.
  static const _daysName = 'usage_days';

  /// Keys the server still has to forget, for a no without internet.
  static const _goneName = 'usage_gone';

  final DateTime Function() clock;

  bool get available => People.instance.available;

  /// Null as long as nobody was asked.
  Future<bool?> get allowed async =>
      (await SharedPreferences.getInstance()).getBool(_answerName);

  /// A child can't agree to this in many countries.
  Future<bool> get tooYoung async =>
      ((await DatabaseService().fetchUserProfile()).age ?? 16) < 16;

  Future<void> allow(bool yes) async {
    await _answer(yes);
    if (yes) await count(Used.app);
    await send();
  }

  Future<void> _answer(bool yes) async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_keyName);
    // At the same time, so that two quick answers can't mix.
    await Future.wait([
      prefs.setBool(_answerName, yes),
      if (yes && key == null) prefs.setString(_keyName, People.newKey()),
      if (!yes && key != null) ...[
        prefs.setStringList(_goneName, [..._gone(prefs), key]),
        prefs.remove(_keyName),
        prefs.remove(_daysName),
      ],
    ]);
  }

  List<String> _gone(SharedPreferences prefs) =>
      prefs.getStringList(_goneName) ?? const [];

  Map<String, dynamic> _days(SharedPreferences prefs) =>
      jsonDecode(prefs.getString(_daysName) ?? '{}') as Map<String, dynamic>;

  Future<void> count(Used part) async {
    final prefs = await SharedPreferences.getInstance();
    if (!available || !prefs.containsKey(_keyName)) return;
    final days = _days(prefs);
    final today = days[dateKey(clock())] ??= <String, dynamic>{};
    today[part.name] = (today[part.name] ?? 0) + 1;
    await prefs.setString(_daysName, jsonEncode(days));
  }

  Future<void> _last = Future.value();

  /// Brings the server up to date. One after the other, so that a day on its
  /// way can't arrive after the no that erases it.
  Future<void> send() => _last = _last.then((_) => _send());

  /// What the server knows of today.
  String? _told;

  Future<void> _send() async {
    if (!available) return;
    final prefs = await SharedPreferences.getInstance();
    // Here, because nothing leaves the phone any other way, and the age can be
    // given, or come with a backup, after the yes.
    if (prefs.containsKey(_keyName) && await tooYoung) await _answer(false);
    try {
      for (final key in _gone(prefs)) {
        await People.instance.ask({'do': 'forget'}, key: key);
        await prefs.setStringList(_goneName, [
          for (final k in _gone(prefs))
            if (k != key) k,
        ]);
      }
      final key = prefs.getString(_keyName);
      if (key == null) return;
      final today = dateKey(clock());
      final first = dateKey(addDays(clock(), -7));
      for (final day in _days(prefs).keys.toList()) {
        final counts = _days(prefs)[day];
        final now = '$key $day $counts';
        // The server takes the last week only.
        final wanted = day.compareTo(first) >= 0 && day.compareTo(today) <= 0;
        if (wanted && now != _told) {
          await People.instance.ask({
            'do': 'count',
            'day': day,
            'counts': counts,
            'version': appVersion,
            'language': (await LocaleProvider.getSavedLocale()).languageCode,
          }, key: key);
          _told = now;
        }
        // Somebody said no while it was on its way.
        if (prefs.getString(_keyName) != key) return;
        if (day != today) {
          await prefs.setString(
            _daysName,
            jsonEncode(_days(prefs)..remove(day)),
          );
        }
      }
    } on PeopleException {
      // No internet: the next time will do.
    }
  }

  /// Stops and erases, or throws when the server can't be told.
  Future<void> forget() async {
    await allow(false);
    final prefs = await SharedPreferences.getInstance();
    if (available && _gone(prefs).isNotEmpty) {
      throw const PeopleException(PeopleProblem.failed);
    }
  }
}
