import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Made by tool/sounds.py, under the same names in assets/sounds.
enum Sound {
  tap,
  tick,
  pop,
  water,
  food,
  lift,
  done,
  record,
  rest,
  party,
  undo,
  chirp,
}

/// Short sounds through the phone's own sound effects: they follow the silent
/// switch, and leave music playing. The other side is `Sounds` in
/// `ios/Runner/AppDelegate.swift` and `MainActivity.kt`.
///
/// Nothing is heard when Quran or prayer is done.
class Sounds {
  static const _channel = MethodChannel('dibs/sounds');
  static const _key = 'sounds';

  static bool _on = true;
  static bool get on => _on;

  static final _last = <Sound, DateTime>{};

  static Future<void> load() async {
    _on = (await SharedPreferences.getInstance()).getBool(_key) ?? true;
    // Nobody waits for it, and a phone without them is only quiet.
    _channel.invokeMethod<void>('load', {
      for (final sound in Sound.values)
        sound.name: 'assets/sounds/${sound.name}.wav',
    }).ignore();
  }

  static Future<void> turn(bool on) async {
    _on = on;
    play(Sound.done);
    await (await SharedPreferences.getInstance()).setBool(_key, on);
  }

  static void play(Sound sound) {
    if (!_on) return;
    // What he does and what was logged can ask for the same one at once.
    final now = DateTime.now(), last = _last[sound];
    if (last != null && now.difference(last).inMilliseconds.abs() < 60) return;
    _last[sound] = now;
    _channel.invokeMethod<void>('play', sound.name).ignore();
  }
}
