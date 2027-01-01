import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/habit.dart';
import '../providers/locale_provider.dart';
import '../utils/dates.dart';
import 'fasting_service.dart';
import 'reminder_schedule.dart';

const _waterRemindersEnabledKey = 'water_reminders_enabled';
const _lastDrinkKey = 'water_last_drink_ms';
const _quietFromKey = 'quiet_from', _quietUntilKey = 'quiet_until';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static NotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // In-memory cache so the settings UI can read the state synchronously after init.
  bool _enabled = false;
  bool get isEnabled => _enabled;

  Quiet? _quiet;

  /// When nothing rings. Null until someone asks for it.
  Quiet? get quiet => _quiet;

  static const _channelId = 'water_reminders';
  static const _channelName = 'Water Reminders';
  static const _channelDesc = 'Reminders to drink water throughout the day';
  static const _restId = 300;
  static const _habitChannelId = 'habit_reminders';
  static const _habitChannelName = 'Habit Reminders';
  static const _habitChannelDesc = 'Reminders for your habits';

  Future<void> initialize() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(initSettings);

    // Ensure Android notification channel exists.
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.defaultImportance,
      ),
    );
    await androidImpl?.createNotificationChannel(
      const AndroidNotificationChannel(
        _habitChannelId,
        _habitChannelName,
        description: _habitChannelDesc,
        importance: Importance.defaultImportance,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_waterRemindersEnabledKey) ?? false;
    _quiet = switch ((
      prefs.getInt(_quietFromKey),
      prefs.getInt(_quietUntilKey),
    )) {
      (final from?, final until?) => (from: from, until: until),
      _ => null,
    };

    _initialized = true;

    // Not awaited: scheduling reminders must not delay startup.
    refresh();
  }

  /// Toggle reminders. Requests permission when enabling.
  /// Returns true if the new state was applied (false if permission was denied).
  Future<bool> setEnabled(bool value) async {
    if (value) {
      final granted = await requestPermissions();
      if (!granted) return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_waterRemindersEnabledKey, value);
    _enabled = value;

    await refresh();
    return true;
  }

  /// Habits are scheduled by their provider, so refresh them as well.
  Future<void> setQuiet(Quiet? quiet) async {
    _quiet = quiet;
    final prefs = await SharedPreferences.getInstance();
    if (quiet == null) {
      await prefs.remove(_quietFromKey);
      await prefs.remove(_quietUntilKey);
    } else {
      await prefs.setInt(_quietFromKey, quiet.from);
      await prefs.setInt(_quietUntilKey, quiet.until);
    }
    await refresh();
  }

  Future<bool> requestPermissions() async {
    if (Platform.isIOS) {
      final iosImpl = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final granted = await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    if (Platform.isAndroid) {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await androidImpl?.requestNotificationsPermission();
      return granted ??
          true; // null means API < 33 where permission is implicit.
    }
    return false;
  }

  Future<void> _queue = Future.value();

  // What the current schedule was built for; unchanged means nothing to do.
  Object? _scheduledFor;

  /// Runs plugin work one at a time, so that a refresh, a toggle and a logged
  /// drink can't interleave. Errors are swallowed: reminders are best-effort.
  Future<void> _enqueue(Future<void> Function() work) {
    return _queue = _queue.then((_) => work()).catchError((Object e) {
      debugPrint('NotificationService: $e');
    });
  }

  /// Schedules the coming days of water reminders, or clears them when turned off.
  /// Called on launch and on resume to keep them topped up and to follow
  /// time zone and language changes.
  Future<void> refresh() {
    _refreshFasting();
    return _refreshWater();
  }

  /// Before a fast starts, and at iftar.
  Future<void> _refreshFasting() => _enqueue(() async {
    if (!_initialized) return;
    final isArabic =
        (await LocaleProvider.getSavedLocale()).languageCode == 'ar';
    final wanted = FastingService.instance.reminders(DateTime.now());
    for (final id in fastReminderIds) {
      if (!wanted.any((r) => r.id == id)) await _plugin.cancel(id);
    }
    for (final r in wanted) {
      await _scheduleAt(
        r.id,
        r.time,
        r.iftar
            ? (isArabic ? 'حان الإفطار' : 'It’s time for iftar')
            : (isArabic ? 'السحور' : 'Suhoor'),
        r.iftar
            ? (isArabic ? 'تقبّل الله' : 'May it be accepted')
            : isArabic
            ? 'يبدأ الصيام الساعة ${clockTime(r.until)}'
            : 'The fast starts at ${clockTime(r.until)}',
        const AndroidNotificationDetails(
          'fasting',
          'Fasting',
          channelDescription: 'Before a fast starts, and at iftar',
        ),
      );
    }
  });

  Future<void> _refreshWater() => _enqueue(() async {
    if (!_initialized) return;
    final now = DateTime.now();
    final isArabic =
        (await LocaleProvider.getSavedLocale()).languageCode == 'ar';
    final fasting = FastingService.instance;
    final target = (
      _enabled,
      isArabic,
      _quiet,
      (
        fasting.enabled,
        fasting.city.id,
        fasting.weekdays,
        fasting.ramadan,
        fasting.whiteDays,
        fasting.moonShift,
        // A new map whenever a day changes.
        fasting.days,
        fasting.fajrOffset,
        fasting.iftarOffset,
      ),
      now.timeZoneOffset,
      now.year,
      now.month,
      now.day,
    );
    if (target == _scheduledFor) return;

    if (!_enabled) {
      for (final id in reminderIds) {
        await _plugin.cancel(id);
      }
      _scheduledFor = target;
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final lastDrinkMs = prefs.getInt(_lastDrinkKey);
    final reminders = upcomingReminders(
      now,
      lastDrink: lastDrinkMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastDrinkMs),
      timesFor: fasting.drinkTimes,
      quiet: _quiet,
    );
    final wanted = {for (final r in reminders) r.id};
    for (final id in reminderIds) {
      if (!wanted.contains(id)) await _plugin.cancel(id);
    }
    for (final reminder in reminders) {
      await _schedule(reminder, isArabic);
    }
    _scheduledFor = target;
  });

  // The habit reminders already handed to the system.
  List<HabitReminder>? _scheduledHabits;

  /// Schedules the coming habit reminders. Cheap when nothing changed, so it
  /// can be called after every tick.
  Future<void> refreshHabits(List<Habit> habits, Set<String> doneToday) =>
      _enqueue(() async {
        if (!_initialized) return;
        final wanted = upcomingHabitReminders(
          habits,
          doneToday,
          DateTime.now(),
          quiet: _quiet,
        );
        if (listEquals(wanted, _scheduledHabits)) return;
        _scheduledHabits = null;
        for (final id in habitReminderIds.skip(wanted.length)) {
          await _plugin.cancel(id);
        }
        for (final r in wanted) {
          await _scheduleAt(
            r.id,
            r.time,
            r.name,
            null,
            const AndroidNotificationDetails(
              _habitChannelId,
              _habitChannelName,
              channelDescription: _habitChannelDesc,
            ),
          );
        }
        _scheduledHabits = wanted;
      });

  /// The end of a rest between two sets. Null takes it back. Nothing shows
  /// while the app is open: the screen says it already.
  Future<void> restEnds(DateTime? at) => _enqueue(() async {
    if (!_initialized) return;
    await _plugin.cancel(_restId);
    if (at == null || !at.isAfter(DateTime.now())) return;
    final isArabic =
        (await LocaleProvider.getSavedLocale()).languageCode == 'ar';
    // shortcut: Android may bring this some minutes late, ask for exact
    // alarms when people there rest with the phone locked.
    await _scheduleAt(
      _restId,
      at,
      isArabic ? 'انتهت الراحة' : 'Rest is over',
      null,
      const AndroidNotificationDetails(
        'workout_rest',
        'Workout Rest',
        channelDescription: 'Says when the rest between two sets is over',
      ),
      ios: const DarwinNotificationDetails(
        presentAlert: false,
        presentBanner: false,
        presentList: false,
        presentSound: false,
      ),
    );
  });

  Future<void> _schedule(Reminder reminder, bool isArabic) {
    final (title, body) = _content(reminder.slot, isArabic);
    return _scheduleAt(
      reminder.id,
      reminder.time,
      title,
      body,
      const AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
      ),
    );
  }

  Future<void> _scheduleAt(
    int id,
    DateTime time,
    String title,
    String? body,
    AndroidNotificationDetails android, {
    DarwinNotificationDetails ios = const DarwinNotificationDetails(),
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      // An exact moment, so the zone it is written in doesn't matter.
      tz.TZDateTime.from(time, tz.UTC),
      NotificationDetails(android: android, iOS: ios),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Called after the user logs water: they don't need a nudge within the
  /// next hour.
  Future<void> rescheduleAfterLog() async {
    if (!_enabled) return;
    final now = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastDrinkKey, now.millisecondsSinceEpoch);
    await _enqueue(() async {
      for (final reminder in upcomingReminders(
        now,
        timesFor: FastingService.instance.drinkTimes,
        quiet: _quiet,
      )) {
        if (reminder.time.difference(now) <= quietAfterDrink) {
          await _plugin.cancel(reminder.id);
        }
      }
    });
  }

  /// Kept bilingual inline because notifications fire outside a BuildContext.
  (String, String) _content(int slot, bool isArabic) {
    const arBodies = [
      'حان وقت شرب الماء',
      'لا تنسَ شرب الماء',
      'جسمك يحتاج ماء',
      'استراحة سريعة للماء',
    ];
    const enBodies = [
      'Time to drink water',
      "Don't forget to drink water",
      'Your body needs water',
      'Quick water break',
    ];
    final bodies = isArabic ? arBodies : enBodies;
    return (
      isArabic ? 'اشرب ماء' : 'Drink water',
      bodies[slot % bodies.length],
    );
  }

  // Exposed for debugging / tests.
  @visibleForTesting
  Future<List<PendingNotificationRequest>> pendingNotifications() {
    return _plugin.pendingNotificationRequests();
  }
}
