import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/units.dart';

const _localeKey = 'app_locale';
const _unitsKey = 'us_units';

class LocaleProvider extends ChangeNotifier {
  Locale _locale;

  LocaleProvider(this._locale);

  Locale get locale => _locale;

  bool get isArabic => _locale.languageCode == 'ar';

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  static Future<Locale> getSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_localeKey);
    if (saved != null) {
      return Locale(saved);
    }
    // Follow device locale, default to Arabic
    final deviceLocale = PlatformDispatcher.instance.locale;
    if (deviceLocale.languageCode == 'en') {
      return const Locale('en');
    }
    return const Locale('ar');
  }

  /// What was chosen, or what the country of the phone uses.
  static Future<void> loadUnits() async {
    final prefs = await SharedPreferences.getInstance();
    usUnits =
        prefs.getBool(_unitsKey) ??
        const {
          'US', 'LR', 'MM', //
        }.contains(PlatformDispatcher.instance.locale.countryCode);
  }

  Future<void> setUsUnits(bool us) async {
    if (us == usUnits) return;
    usUnits = us;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_unitsKey, us);
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, locale.languageCode);
  }

  Future<void> toggleLocale() async {
    final newLocale = isArabic ? const Locale('en') : const Locale('ar');
    await setLocale(newLocale);
  }
}
