import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';
import '../models/habit.dart';
import '../providers/locale_provider.dart';
import '../utils/dates.dart';
import 'fasting_service.dart';
import 'parts.dart';
import 'reminder_schedule.dart';
import 'told.dart';
import 'widget_service.dart';

const _waterRemindersEnabledKey = 'water_reminders_enabled';
const _lastDrinkKey = 'water_last_drink_ms';
const _quietFromKey = 'quiet_from', _quietUntilKey = 'quiet_until';

/// The answers on a notification.
const _drink = 'drink', _tick = 'tick', _later = 'later';

/// What one tap on a water reminder logs.
const _glassMl = 330;

/// An answer on a notification. It is only written down here, and the app
/// takes it when it opens.
@pragma('vm:entry-point')
Future<void> answerNotice(NotificationResponse response) async {
  DartPluginRegistrant.ensureInitialized();
  final payload = response.payload ?? '';
  final (:habit, :day) = aboutHabit(payload);
  final now = DateTime.now();
  final id = const Uuid().v4();
  switch (response.actionId) {
    case _drink:
      await WidgetService.tellNotice(
        (n) => Told(n: n, id: id, at: now, kind: 'water', ml: _glassMl),
      );
    case _tick when habit.isNotEmpty:
      await WidgetService.tellNotice(
        (n) => Told(n: n, id: id, at: day ?? now, kind: 'habit', habit: habit),
      );
    case _later:
      await NotificationService.instance._askAgain(payload);
  }
}

/// What a habit reminder is about, from its payload: `id` or `id|2027-01-02`.
/// The day comes as its noon, which belongs to it while fasting as well.
({String habit, DateTime? day}) aboutHabit(String payload) {
  final [habit, ...rest] = payload.split('|');
  final day = DateTime.tryParse(rest.firstOrNull ?? '');
  return (habit: habit, day: day?.copyWith(hour: 12));
}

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
  static const _waterAgainId = 320, _habitAgainId = 321;
  static const _habitChannelId = 'habit_reminders';
  static const _habitChannelName = 'Habit Reminders';
  static const _habitChannelDesc = 'Reminders for your habits';

  Future<void> initialize() async {
    if (_initialized) return;

    // shortcut: the answers keep their language until the next start, set them
    // again in refresh when someone notices.
    final isArabic =
        (await LocaleProvider.getSavedLocale()).languageCode == 'ar';
    await _plugin.initialize(
      InitializationSettings(
        android: const AndroidInitializationSettings('symbol'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            for (final kind in [_drink, _tick])
              DarwinNotificationCategory(
                kind,
                actions: [
                  for (final (id, words) in _answers(kind, isArabic))
                    DarwinNotificationAction.plain(id, words),
                ],
              ),
          ],
        ),
      ),
      onDidReceiveBackgroundNotificationResponse: answerNotice,
    );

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

  /// Nothing rings any more, and what was asked for is forgotten.
  Future<void> forget() => _enqueue(() async {
    _enabled = false;
    _quiet = null;
    _scheduledFor = _scheduledHabits = null;
    if (_initialized) await _plugin.cancelAll();
  });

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
    final on = _enabled && Parts.instance.shows(AppPart.water);
    final target = (
      on,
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

    if (!on) {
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
          Parts.instance.shows(AppPart.habits) ? habits : const [],
          doneToday,
          DateTime.now(),
          quiet: _quiet,
        );
        if (listEquals(wanted, _scheduledHabits)) return;
        _scheduledHabits = null;
        final isArabic =
            (await LocaleProvider.getSavedLocale()).languageCode == 'ar';
        for (final id in habitReminderIds.skip(wanted.length)) {
          await _plugin.cancel(id);
        }
        for (final r in wanted) {
          await _scheduleAt(
            r.id,
            r.time,
            r.name,
            null,
            _android(_tick, isArabic),
            ios: const DarwinNotificationDetails(categoryIdentifier: _tick),
            payload: '${r.habit}|${dateKey(r.day)}',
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
      _android(_drink, isArabic),
      ios: const DarwinNotificationDetails(categoryIdentifier: _drink),
    );
  }

  static List<(String, String)> _answers(String kind, bool isArabic) => [
    kind == _drink
        ? (_drink, isArabic ? '$_glassMl مل' : '$_glassMl ml')
        : (_tick, isArabic ? 'تم' : 'Done'),
    (_later, isArabic ? 'بعد ساعة' : 'In an hour'),
  ];

  static AndroidNotificationDetails _android(String kind, bool isArabic) =>
      AndroidNotificationDetails(
        kind == _drink ? _channelId : _habitChannelId,
        kind == _drink ? _channelName : _habitChannelName,
        channelDescription: kind == _drink ? _channelDesc : _habitChannelDesc,
        actions: [
          for (final (id, words) in _answers(kind, isArabic))
            AndroidNotificationAction(id, words),
        ],
      );

  /// Once more in an hour. Without a [payload] it is about water.
  Future<void> _askAgain(String payload) async {
    final isArabic =
        (await LocaleProvider.getSavedLocale()).languageCode == 'ar';
    final at = DateTime.now().add(const Duration(hours: 1));
    if (payload.isEmpty) {
      await _plugin.cancel(_waterAgainId);
      return _schedule((id: _waterAgainId, slot: 0, time: at), isArabic);
    }
    final name = await WidgetService.habitName(aboutHabit(payload).habit);
    if (name == null) return;
    await _scheduleAt(
      _habitAgainId,
      at,
      name,
      null,
      _android(_tick, isArabic),
      ios: const DarwinNotificationDetails(categoryIdentifier: _tick),
      payload: payload,
    );
  }

  Future<void> _scheduleAt(
    int id,
    DateTime time,
    String title,
    String? body,
    AndroidNotificationDetails android, {
    DarwinNotificationDetails ios = const DarwinNotificationDetails(),
    String? payload,
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      // An exact moment, so the zone it is written in doesn't matter.
      tz.TZDateTime.from(time, tz.UTC),
      NotificationDetails(android: android, iOS: ios),
      payload: payload,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Called after the user logs water: they don't need a nudge within the
  /// hour after [drunk], which is now unless it was logged outside the app.
  Future<void> rescheduleAfterLog([DateTime? drunk]) async {
    if (!_enabled) return;
    final now = drunk ?? DateTime.now();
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
      isArabic ? 'تشرب ماء؟' : 'Some water?',
      bodies[slot % bodies.length],
    );
  }

  // Exposed for debugging / tests.
  @visibleForTesting
  Future<List<PendingNotificationRequest>> pendingNotifications() {
    return _plugin.pendingNotificationRequests();
  }
}
