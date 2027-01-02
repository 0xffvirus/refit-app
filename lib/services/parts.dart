import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'people.dart';

/// What people can have in the app, in the order it is offered. The names are
/// stored: add, never rename.
enum AppPart { habits, water, food, workout, sleep, body, fasting, coach }

/// Which parts somebody wants to see. One that is off is hidden and rings no
/// more, and everything logged in it is kept.
class Parts extends ChangeNotifier {
  static final Parts instance = Parts();
  static const _key = 'parts_hidden';

  /// What is hidden, so that a part that is new is seen by everyone. Null
  /// until somebody has chosen.
  Set<String>? _hidden;

  bool get chosen => _hidden != null;
  bool shows(AppPart part) => !(_hidden?.contains(part.name) ?? false);

  /// Days that are shared can't be hidden from the one who shares them.
  bool mayHide(AppPart part) => switch (part) {
    AppPart.coach => switch (People.instance.mine) {
      null => true,
      final mine => mine.coach == null && mine.people.isEmpty,
    },
    _ => true,
  };

  /// The parts there are in this build.
  static List<AppPart> get all => [
    for (final part in AppPart.values)
      if (part != AppPart.coach || People.instance.available) part,
  ];

  /// Whether Progress has a story to tell.
  bool get hasProgress => const [
    AppPart.habits,
    AppPart.water,
    AppPart.food,
    AppPart.workout,
    AppPart.body,
  ].any(shows);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _hidden = prefs.getStringList(_key)?.toSet();
    notifyListeners();
  }

  Future<void> set(AppPart part, bool on) =>
      _keep(on ? ({...?_hidden}..remove(part.name)) : {...?_hidden, part.name});

  /// Hides everything but [parts]: the answer in the first run.
  Future<void> only(Set<AppPart> parts) => _keep({
    for (final part in all)
      if (!parts.contains(part)) part.name,
  });

  Future<void> _keep(Set<String> hidden) async {
    _hidden = hidden;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, hidden.toList());
  }
}
