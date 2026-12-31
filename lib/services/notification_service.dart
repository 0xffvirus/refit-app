import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../providers/locale_provider.dart';
import 'reminder_schedule.dart';

const _waterRemindersEnabledKey = 'water_reminders_enabled';
const _lastDrinkKey = 'water_last_drink_ms';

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

  static const _channelId = 'water_reminders';
  static const _channelName = 'Water Reminders';
  static const _channelDesc = 'Reminders to drink water throughout the day';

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

    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_waterRemindersEnabledKey) ?? false;

    _initialized = true;

    // Not awaited: scheduling a week of reminders must not delay startup.
    refresh();
  }

  /// Toggle reminders. Requests permission when enabling.
  /// Returns true if the new state was applied (false if permission was denied).
  Future<bool> setEnabled(bool value) async {
    if (value) {
      final granted = await _requestPermissions();
      if (!granted) return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_waterRemindersEnabledKey, value);
    _enabled = value;

    await refresh();
    return true;
  }

  Future<bool> _requestPermissions() async {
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

  /// Schedules the coming week of reminders, or clears them when turned off.
  /// Called on launch and on resume to keep the week topped up and to follow
  /// time zone and language changes.
  Future<void> refresh() => _enqueue(() async {
    if (!_initialized) return;
    final now = DateTime.now();
    final isArabic =
        (await LocaleProvider.getSavedLocale()).languageCode == 'ar';
    final target = (
      _enabled,
      isArabic,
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

  Future<void> _schedule(Reminder reminder, bool isArabic) async {
    final (title, body) = _content(reminder.slot, isArabic);
    await _plugin.zonedSchedule(
      reminder.id,
      title,
      body,
      // An exact moment, so the zone it is written in doesn't matter.
      tz.TZDateTime.from(reminder.time, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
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
      for (final reminder in upcomingReminders(now)) {
        if (reminder.time.difference(now) <= quietAfterDrink) {
          await _plugin.cancel(reminder.id);
        }
      }
    });
  }

  /// Kept bilingual inline because notifications fire outside a BuildContext.
  (String, String) _content(int slot, bool isArabic) {
    const arBodies = [
      'حان وقت شرب الماء 💧',
      'لا تنسَ شرب الماء',
      'جسمك يحتاج ماء',
      'استراحة سريعة للماء',
    ];
    const enBodies = [
      'Time to drink water 💧',
      "Don't forget to drink water",
      'Your body needs water',
      'Quick water break',
    ];
    final bodies = isArabic ? arBodies : enBodies;
    return (isArabic ? 'اشرب ماء' : 'Drink Water', bodies[slot % bodies.length]);
  }

  // Exposed for debugging / tests.
  @visibleForTesting
  Future<List<PendingNotificationRequest>> pendingNotifications() {
    return _plugin.pendingNotificationRequests();
  }
}
