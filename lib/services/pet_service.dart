import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How much of the pet people want to see. With [off], the real object stands
/// where he would and the app works the same.
enum PetMode { full, small, off }

class PetService extends ChangeNotifier {
  static final PetService instance = PetService();
  static const _key = 'pet_mode';

  PetMode _mode = PetMode.full;
  PetMode get mode => _mode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _mode = PetMode.values.asNameMap()[prefs.getString(_key)] ?? PetMode.full;
    notifyListeners();
  }

  Future<void> setMode(PetMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}
