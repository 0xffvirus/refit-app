import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/dates.dart';
import 'fasting_service.dart';

/// What the rest between two sets shows on the lock screen. The words come
/// from the app, because the lock screen has no translations of its own.
typedef LiveRest = ({
  /// Null when it is over.
  DateTime? ends,
  Duration total,
  String exercise,
  String next,

  /// The set to come, and the button that logs it.
  String set,
  String done,
});

/// The rest timer and the hours until iftar on the lock screen of an iPhone.
/// Other phones don't have it, and everything here does nothing there.
/// The other side is `LiveActivities` in `ios/Runner/AppDelegate.swift`.
class LiveActivity {
  static final instance = LiveActivity();
  static const _channel = MethodChannel('dibs/live');
  static const _shownKey = 'iftar_shown';

  /// iOS ends one after eight hours.
  static const _longest = Duration(hours: 8);

  Future<void> Function(String)? _answer;

  Future<void> _call(String method, [Map<String, Object?>? data]) async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>(method, data);
    } catch (e) {
      debugPrint('LiveActivity: $e');
    }
  }

  /// Calls [answer] with `less`, `more`, `skip` or `done` when a button is
  /// pressed. Null stops that.
  void listen(Future<void> Function(String)? answer) {
    _answer = answer;
    _channel.setMethodCallHandler((call) async {
      final answer = _answer;
      if (answer == null) return false;
      await answer(call.method);
      return true;
    });
  }

  Future<void> rest(LiveRest rest, {required bool arabic}) => _call('rest', {
    'arabic': arabic,
    'ends': rest.ends?.millisecondsSinceEpoch,
    'total': rest.total.inSeconds,
    'exercise': rest.exercise,
    'next': rest.next,
    'set': rest.set,
    'done': rest.done,
  });

  Future<void> endRest() => _call('endRest');

  Future<void> end() async {
    await endRest();
    await _call('endFast');
  }

  /// Shows how long it is until iftar. Once a day, because someone who swiped
  /// it away doesn't want it back.
  Future<void> followFast({required bool arabic}) async {
    if (!Platform.isIOS) return;
    final now = DateTime.now();
    final phase = FastingService.instance.phaseAt(now);
    if (phase == null || !phase.fasting) return _call('endFast');
    if (phase.to.difference(now) > _longest) return;
    final prefs = await SharedPreferences.getInstance();
    final day = dateKey(now);
    if (prefs.getString(_shownKey) == day) return;
    await prefs.setString(_shownKey, day);
    await _call('fast', {
      'arabic': arabic,
      'from': phase.from.millisecondsSinceEpoch,
      'to': phase.to.millisecondsSinceEpoch,
    });
  }
}
