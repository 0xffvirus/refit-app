import 'dart:math';
import '../l10n/app_localizations.dart';
import '../models/program.dart';
import 'exercise_names.dart';
import 'exercises.dart';

/// The most a program can have, which the server checks too.
const _mostDays = 12, _mostItems = 20;

/// One day of a program from somewhere else. [weekday] is 0 on Sunday, and
/// null when it isn't said.
typedef BroughtDay = ({String title, int? weekday, List<PlanItem> items});

/// An exercise as somebody else calls it, with what is known about it. One
/// that isn't in the app keeps its name.
PlanItem itemNamed(
  String name, {
  int? sets,
  int? reps,
  int? seconds,
  int? rest,
  bool linked = false,
}) {
  final key = exerciseNamed(name) ?? _cut(name, 60);
  final usual = PlanItem.of(key);
  final count = exerciseOf(key).load.timed ? seconds : reps;
  return PlanItem(
    exercise: key,
    sets: (sets ?? usual.sets).clamp(1, 20),
    reps: (count == null || count < 1 ? usual.reps : count).clamp(1, 3600),
    rest: (rest ?? usual.rest).clamp(0, 600),
    linked: linked,
  );
}

String _cut(String text, int most) =>
    String.fromCharCodes(text.trim().runes.take(most)).trim();

/// A week out of [days]. Without weekdays they are spread over it.
Program programOfDays(String name, List<BroughtDay> days) {
  final lists = <DayKind, List<PlanItem>>{};
  final week = List.filled(7, DayKind.rest);
  final kinds = <DayKind>[];
  for (final (i, day) in days.take(_mostDays).indexed) {
    final title = day.title.trim().isEmpty ? '${i + 1}' : day.title;
    var kind = AppLocalizations.dayNamed(title);
    // The same name for something else.
    for (var n = 2; lists.containsKey(kind) || kind == DayKind.rest; n++) {
      kind = DayKind('${_cut(title, DayKind.longest - 3)} $n');
    }
    final seen = <String>{};
    lists[kind] = PlanItem.tidy(
      [
        for (final item in day.items)
          if (seen.add(item.exercise)) item,
      ].take(_mostItems).toList(),
    );
    kinds.add(kind);
  }
  if (days.any((d) => d.weekday != null)) {
    for (final (i, kind) in kinds.indexed) {
      if (days[i].weekday case final d?) week[d] = kind;
    }
  } else {
    final places = Program.spread[kinds.length] ?? List.generate(7, (i) => i);
    for (final (i, d) in places.take(kinds.length).indexed) {
      week[d] = kinds[i];
    }
  }
  return Program(
    name: _cut(name, DayKind.longest),
    split: TrainingSplit.own,
    kit: Kit.gym,
    days: week,
    lists: lists,
  );
}

/// The program somebody follows, out of the workouts they exported from Hevy
/// or Lyfta: those apps only give what was done. The fullest of the last four
/// weeks gives the days. Null when there is nothing in [csv] to read.
Program? programOfWorkouts(String csv) {
  final done = _workouts(csv);
  if (done.isEmpty) return null;
  final last = done.first.date;
  // In UTC every day has 24 hours.
  DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  int ago(_Done w) => day(last).difference(day(w.date)).inDays;
  final recent = done.where((w) => ago(w) < 28).toList();
  int trained(int week) => {
    for (final w in recent)
      if (ago(w) ~/ 7 == week) w.date.weekday,
  }.length;
  var best = 0;
  for (var week = 1; week < 4; week++) {
    if (trained(week) > trained(best)) best = week;
  }

  // One of each, as it was done last.
  final days = <({String title, List<PlanItem> items, Set<int> on})>[];
  for (final w in recent) {
    final keys = {for (final i in w.items) i.exercise};
    final known = days.where((d) {
      final shared = d.items.where((i) => keys.contains(i.exercise)).length;
      // "Morning workout" can be a different one each morning.
      return d.title == w.title &&
          shared * 2 >= min(keys.length, d.items.length);
    }).firstOrNull;
    final one = known ?? (title: w.title, items: w.items, on: <int>{});
    if (known == null) days.add(one);
    if (ago(w) ~/ 7 == best) one.on.add(w.date.weekday % 7);
  }

  final program = programOfDays(
    csv.toLowerCase().contains('exercise_title') ? 'Hevy' : 'Lyfta',
    [for (final d in days) (title: d.title, weekday: null, items: d.items)],
  );
  final kinds = program.lists.keys.toList();
  return program.copyWith(
    days: [
      for (var d = 0; d < 7; d++)
        [
              for (final (i, kind) in kinds.indexed)
                if (days[i].on.contains(d)) kind,
            ].firstOrNull ??
            DayKind.rest,
    ],
  );
}

typedef _Done = ({DateTime date, String title, List<PlanItem> items});

/// Newest first.
List<_Done> _workouts(String csv) {
  final rows = _rows(csv);
  if (rows.isEmpty) return const [];
  final head = [
    for (final cell in rows.first)
      cell.replaceAll('\uFEFF', '').trim().toLowerCase().replaceAll(' ', '_'),
  ];
  int at(List<String> names) => head.indexWhere(names.contains);
  final title = at(['title']),
      start = at(['start_time', 'date']),
      exercise = at(['exercise_title', 'exercise']),
      together = at(['superset_id']),
      reps = at(['reps']),
      time = at(['duration_seconds', 'time']),
      type = at(['set_type']);
  if (title < 0 || start < 0 || exercise < 0) return const [];

  final workouts = <String, List<List<String>>>{};
  for (final row in rows.skip(1)) {
    if (row.length < head.length || row[exercise].trim().isEmpty) continue;
    (workouts['${row[start]}\n${row[title]}'] ??= []).add(row);
  }
  return [
      for (final sets in workouts.values)
        if (_dateOf(sets.first[start]) case final date?)
          (
            date: date,
            title: sets.first[title].trim(),
            items: _items(
              sets,
              exercise: (r) => r[exercise].trim(),
              together: (r) => together < 0 ? '' : _plain(r[together]),
              reps: (r) => reps < 0 ? null : double.tryParse(r[reps])?.round(),
              seconds: (r) => time < 0 ? null : _seconds(r[time]),
              warmUp: (r) =>
                  type >= 0 && r[type].toLowerCase().startsWith('warmup'),
            ),
          ),
    ].where((w) => w.items.isNotEmpty).toList()
    ..sort((a, b) => b.date.compareTo(a.date));
}

List<PlanItem> _items(
  List<List<String>> rows, {
  required String Function(List<String>) exercise,
  required String Function(List<String>) together,
  required int? Function(List<String>) reps,
  required int? Function(List<String>) seconds,
  required bool Function(List<String>) warmUp,
}) {
  final sets = <String, List<List<String>>>{};
  for (final row in rows) {
    if (!warmUp(row)) (sets[exercise(row)] ??= []).add(row);
  }
  final all = sets.entries.toList();
  return [
    for (final (i, MapEntry(key: name, value: done)) in all.indexed)
      itemNamed(
        name,
        sets: done.length,
        reps: _usual(done.map(reps)),
        seconds: _usual(done.map(seconds)),
        linked:
            i < all.length - 1 &&
            together(done.first).isNotEmpty &&
            together(done.first) == together(all[i + 1].value.first),
      ),
  ];
}

/// The one there are most of, and the larger of two.
int? _usual(Iterable<int?> numbers) {
  final times = <int, int>{};
  for (final n in numbers.nonNulls.where((n) => n > 0)) {
    times[n] = (times[n] ?? 0) + 1;
  }
  int? best;
  for (final MapEntry(key: n, value: count) in times.entries) {
    final most = times[best] ?? 0;
    if (count > most || count == most && n > best!) best = n;
  }
  return best;
}

String _plain(String cell) => cell.trim() == 'null' ? '' : cell.trim();

/// `90`, `1:30` or `1:02:30`.
int? _seconds(String cell) {
  var all = 0;
  for (final part in _plain(cell).split(':')) {
    final n = double.tryParse(part);
    if (n == null) return null;
    all = all * 60 + n.round();
  }
  return all;
}

const _months = [
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
  'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
];

/// `2026-12-19 20:44:00`, or Hevy's `19 Dec 2026, 20:44`.
DateTime? _dateOf(String cell) {
  final text = cell.trim();
  if (DateTime.tryParse(text) case final date?) return date;
  final year = RegExp(r'\b\d{4}\b').firstMatch(text)?[0];
  final day = RegExp(r'\b\d{1,2}\b').firstMatch(text)?[0];
  final month = RegExp('[A-Za-z]{3}').firstMatch(text)?[0]?.toLowerCase();
  final m = _months.indexOf(month ?? '') + 1;
  if (year == null || day == null || m == 0) return null;
  return DateTime(int.parse(year), m, int.parse(day));
}

/// The cells of a file with commas, where one in quotes can hold anything.
List<List<String>> _rows(String csv) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void next() {
    row.add(cell.toString());
    cell.clear();
  }

  void end() {
    next();
    if (row.length > 1 || row.single.isNotEmpty) rows.add(row);
    row = [];
  }

  for (var i = 0; i < csv.length; i++) {
    final c = csv[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < csv.length && csv[i + 1] == '"') {
        cell.write(c);
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      next();
    } else if (c == '\n') {
      end();
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  end();
  return rows;
}
