import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Turns speech into words with the phone's own recogniser.
class Ears {
  static Ears instance = Ears();

  final _speech = SpeechToText();
  ValueChanged<String>? _onWords;
  VoidCallback? _onEnd;

  /// Listens until it gets quiet, or until [stop]. [onWords] gets everything
  /// heard so far and [onEnd] comes once at the end. False when the phone
  /// can't listen or isn't allowed to.
  Future<bool> listen({
    required bool arabic,
    required ValueChanged<String> onWords,
    required VoidCallback onEnd,
  }) async {
    try {
      final able = await _speech.initialize(
        onStatus: (status) {
          if (status == SpeechToText.doneStatus) _end();
        },
        onError: (_) => _end(),
      );
      if (!able) return false;
      _onWords = onWords;
      _onEnd = onEnd;
      await _speech.listen(
        onResult: (result) => _onWords?.call(result.recognizedWords),
        listenOptions: SpeechListenOptions(
          localeId: await _locale(arabic ? 'ar' : 'en'),
          listenFor: const Duration(seconds: 40),
          pauseFor: const Duration(seconds: 3),
          listenMode: ListenMode.dictation,
        ),
      );
      return true;
    } catch (e) {
      debugPrint('Ears: $e');
      _onWords = null;
      _onEnd = null;
      return false;
    }
  }

  /// The phone's own kind of [language], or the first one it knows.
  Future<String?> _locale(String language) async {
    bool fits(LocaleName? l) => l?.localeId.startsWith(language) ?? false;
    final own = await _speech.systemLocale();
    if (fits(own)) return own!.localeId;
    return (await _speech.locales()).where(fits).firstOrNull?.localeId;
  }

  void _end() {
    final end = _onEnd;
    _onEnd = null;
    _onWords = null;
    end?.call();
  }

  /// That was all. What was heard is kept.
  Future<void> stop() => _speech.stop();

  /// Forget it.
  Future<void> cancel() {
    _onEnd = null;
    _onWords = null;
    return _speech.cancel();
  }
}
