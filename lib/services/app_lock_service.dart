import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _appLockKey = 'app_lock_enabled';

/// Optional lock using the phone's own face, fingerprint or passcode check.
class AppLockService {
  static final AppLockService instance = AppLockService();

  final _auth = LocalAuthentication();
  bool _enabled = false;

  bool get isEnabled => _enabled;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_appLockKey) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_appLockKey, value);
    _enabled = value;
  }

  /// False when the phone has no screen lock set up.
  Future<bool> canAuthenticate() => _auth.isDeviceSupported();

  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } on PlatformException {
      return false;
    }
  }
}
