import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How much of the pet people want to see. With [off], the real object stands
/// where he would and the app works the same.
enum PetMode { full, small, off }

/// What he can wear. The names are stored: add, never rename.
enum Outfit { none, scarf, glasses, headband, bowtie, flower }

/// How his place looks. The names are stored: add, never rename.
enum Den { clay, reeds, tiles, stars }

/// Names to choose from, in English and Arabic. The first is his own.
const petNames = [
  ('Dibs', 'دبس'),
  ('Tamr', 'تمر'),
  ('Rimal', 'رمال'),
  ('Hail', 'هيل'),
];

class PetService extends ChangeNotifier {
  static final PetService instance = PetService();
  static const _key = 'pet_mode', _nameKey = 'pet_name';
  static const _wearKey = 'pet_outfit', _denKey = 'pet_den';
  static const longestName = 14;

  PetService([
    this._mode = PetMode.full,
    this._outfit = Outfit.none,
    this._den = Den.clay,
  ]);

  PetMode _mode;
  PetMode get mode => _mode;

  Outfit _outfit;
  Outfit get outfit => _outfit;

  Den _den;
  Den get den => _den;

  String? _name;

  /// What he is called. The names of [petNames] follow the language.
  String nameIn({required bool arabic}) {
    final name = _name ?? petNames.first.$1;
    for (final (en, ar) in petNames) {
      if (name == en || name == ar) return arabic ? ar : en;
    }
    return name;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _mode = PetMode.values.asNameMap()[prefs.getString(_key)] ?? PetMode.full;
    _name = prefs.getString(_nameKey);
    _outfit =
        Outfit.values.asNameMap()[prefs.getString(_wearKey)] ?? Outfit.none;
    _den = Den.values.asNameMap()[prefs.getString(_denKey)] ?? Den.clay;
    notifyListeners();
  }

  Future<void> setMode(PetMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }

  Future<void> setName(String name) async {
    _name = name;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name);
  }

  Future<void> setOutfit(Outfit outfit) async {
    _outfit = outfit;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_wearKey, outfit.name);
  }

  Future<void> setDen(Den den) async {
    _den = den;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_denKey, den.name);
  }
}
