import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart' as share;
import '../../l10n/app_localizations.dart';
import '../../models/people.dart';
import '../../models/program.dart';
import '../../services/database_service.dart';
import '../../services/people.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

/// A screen in one world: a top row, and a list under it.
class CoachPage extends StatelessWidget {
  final World world;
  final String title;
  final VoidCallback? onMore;
  final List<Widget> children;
  final Widget? foot;

  const CoachPage({
    super.key,
    required this.world,
    required this.title,
    this.onMore,
    required this.children,
    this.foot,
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: world.isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark,
    child: Scaffold(
      backgroundColor: world.field,
      bottomNavigationBar: foot,
      body: InWorld(
        world,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    TopIcon(
                      'back',
                      MaterialLocalizations.of(context).backButtonTooltip,
                      () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 4),
                    TopTitle(title),
                    if (onMore != null)
                      TopIcon(
                        'more',
                        AppLocalizations.of(context).more,
                        onMore!,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    24 +
                        (foot == null
                            ? MediaQuery.viewPaddingOf(context).bottom
                            : 0),
                  ),
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The large words at the top of a screen, and a line under them.
class Headline extends StatelessWidget {
  final String text, note;

  const Headline(this.text, {super.key, this.note = ''});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 0, 6, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            text,
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.2),
            style: askStyle(
              AppLocalizations.of(context),
              // A letter can be long.
              text.length > 90
                  ? 28
                  : text.length > 40
                  ? 36
                  : 46,
            ),
          ),
        ),
        if (note.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(note, style: const TextStyle(fontSize: 20, height: 1.35)),
        ],
      ],
    ),
  );
}

String peopleProblemText(AppLocalizations l, PeopleProblem problem) =>
    switch (problem) {
      PeopleProblem.gone => l.peopleGone,
      PeopleProblem.limit => l.peopleLimit,
      PeopleProblem.plus => l.peoplePlus,
      PeopleProblem.banned => l.peopleBanned,
      PeopleProblem.failed => l.peopleFailed,
    };

/// Does something on the server and says so when it did not work.
Future<bool> tryPeople(
  BuildContext context,
  Future<void> Function() action, {
  String? gone,
}) async {
  try {
    await action();
    return true;
  } on PeopleException catch (e) {
    if (context.mounted) {
      final l = AppLocalizations.of(context);
      showMessage(
        context,
        e.problem == PeopleProblem.gone && gone != null
            ? gone
            : peopleProblemText(l, e.problem),
      );
    }
    return false;
  }
}

/// Makes sure others can see who this is. Says what the server keeps and what
/// is not allowed first, and then asks for a name.
Future<bool> haveName(BuildContext context) async {
  if (await People.instance.hasAccount) return true;
  if (!context.mounted) return false;
  final l = AppLocalizations.of(context);
  final agreed = await showSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
            child: Text(
              l.peopleRulesNote,
              style: const TextStyle(fontSize: 19, height: 1.35),
            ),
          ),
          BigButton(l.agree, onPressed: () => Navigator.pop(sheet, true)),
          const SizedBox(height: 6),
          BigButton(
            l.cancel,
            quiet: true,
            onPressed: () => Navigator.pop(sheet, false),
          ),
        ],
      ),
    ),
    title: l.peopleRules,
    world: World.calm,
  );
  if (agreed != true) return false;
  final known = (await DatabaseService().fetchUserProfile()).name ?? '';
  if (!context.mounted) return false;
  final name = await askText(
    context,
    title: l.peopleName,
    label: l.peopleNameLabel,
    value: known.length > 40 ? '' : known,
    max: 40,
  );
  if (name == null || !context.mounted) return false;
  return tryPeople(context, () => People.instance.setName(name));
}

/// Asks what is wrong. Null when it was closed.
Future<String?> askReport(BuildContext context, {String note = ''}) {
  final l = AppLocalizations.of(context);
  return showSheet<String>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text(
                note,
                style: const TextStyle(fontSize: 19, height: 1.35),
              ),
            ),
          Panel.rows(
            children: [
              for (final why in const ['rude', 'unsafe', 'spam', 'other'])
                ItemRow(
                  title: l.reportReason(why),
                  onTap: () => Navigator.pop(sheet, why),
                ),
            ],
          ),
        ],
      ),
    ),
    title: l.reportWhy,
  );
}

/// Reports whoever is on the other side of [link], which ends it.
Future<bool> reportPerson(BuildContext context, String link) async {
  final l = AppLocalizations.of(context);
  final why = await askReport(context, note: l.reportEndsIt);
  if (why == null || !context.mounted) return false;
  final done = await tryPeople(
    context,
    () => People.instance.report(why, link: link),
  );
  if (done && context.mounted) showMessage(context, l.reported);
  return done;
}

/// Ends the connection after asking.
Future<bool> stopWith(BuildContext context, String link, String name) async {
  final l = AppLocalizations.of(context);
  final sure = await showSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigButton(l.stopIt, onPressed: () => Navigator.pop(sheet, true)),
          const SizedBox(height: 6),
          BigButton(
            l.cancel,
            quiet: true,
            onPressed: () => Navigator.pop(sheet, false),
          ),
        ],
      ),
    ),
    title: l.stopSharingAsk(name),
    world: World.calm,
  );
  if (sure != true || !context.mounted) return false;
  return tryPeople(context, () => People.instance.stop(link));
}

/// "Today at 12:40", or the day.
String whenWords(AppLocalizations l, DateTime at) => l.listed([
  isSameDay(at, DateTime.now()) ? l.today : l.shortMonthDay(at),
  clockTime(at),
]);

const shareWorlds = {
  Share.food: World.food,
  Share.water: World.water,
  Share.workouts: World.move,
  Share.habits: World.done,
  Share.weight: World.wine,
};

/// One day as the coach sees it: a colour for each thing that is shared.
class DayTiles extends StatelessWidget {
  final Set<Share> sees;
  final SharedDay? day;

  /// Also lists what is not shared, for the one who shares.
  final bool all;

  const DayTiles({
    super.key,
    required this.sees,
    required this.day,
    this.all = false,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = [
      for (final share in Share.values)
        if (all || sees.contains(share)) share,
    ];
    return Column(
      children: [
        for (final (i, share) in shown.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 3),
            child: _tile(
              l,
              share,
              BorderRadius.vertical(
                top: Radius.circular(i == 0 ? 26 : 8),
                bottom: Radius.circular(i == shown.length - 1 ? 26 : 8),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tile(AppLocalizations l, Share share, BorderRadius corners) {
    final on = sees.contains(share);
    final world = on ? shareWorlds[share]! : World.night;
    final (value, detail) = on ? _words(l, share) : (l.notShared, '');
    return InWorld(
      world,
      paint: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: on ? world.field : World.night.raised,
          borderRadius: corners,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 14,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 104),
                  child: Text(
                    l.shareName(share.name),
                    style: const TextStyle(fontSize: 19, height: 1.25),
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (detail.isNotEmpty)
              Text(detail, style: const TextStyle(fontSize: 17, height: 1.4)),
          ],
        ),
      ),
    );
  }

  /// The number of the day, and what it is made of.
  (String, String) _words(AppLocalizations l, Share share) {
    String of(double value, double goal, String unit) => goal > 0
        ? '${l.someOf(formatNumber(value), formatNumber(goal))} $unit'
        : '${formatNumber(value)} $unit';
    switch (share) {
      case Share.food:
        final food = day?.food;
        return (food == null ? '–' : of(food.kcal, food.goal, l.kcal), '');
      case Share.water:
        final water = day?.water;
        return (water == null ? '–' : of(water.ml, water.goal, l.ml), '');
      case Share.workouts:
        final sets = day?.workouts ?? const [];
        if (sets.isEmpty) return (day == null ? '–' : l.noWorkout, '');
        final byName = <String, List<String>>{};
        for (final s in sets) {
          final words = setWords(l, s.exercise, s.weight, s.reps);
          (byName[nameOf(l, s.exercise)] ??= []).add(
            s.sets > 1 ? '$words (${s.sets})' : words,
          );
        }
        return (
          l.setCount(sets.fold(0, (n, s) => n + s.sets)),
          [
            for (final MapEntry(key: name, value: words) in byName.entries)
              '$name: ${l.listed(words)}',
          ].join('\n'),
        );
      case Share.habits:
        final habits = day?.habits;
        if (habits == null) return ('–', '');
        return (
          l.doneOf(habits.where((h) => h.done).length, habits.length),
          l.listed([
            for (final h in habits)
              if (h.done) h.name,
          ]),
        );
      case Share.weight:
        final kg = day?.weight;
        return (kg == null ? '–' : '${weightOf(kg)} ${l.kg}', '');
    }
  }
}

/// The program in [note], or null when this app can't read it.
Program? programOf(Note note) {
  try {
    return Program.fromJson(note.body);
  } catch (_) {
    return null;
  }
}

/// The seven days of a program, side by side.
class ProgramWeek extends StatelessWidget {
  final Program program;

  const ProgramWeek(this.program, {super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        for (final (i, day) in program.days.indexed) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              height: 84,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              decoration: BoxDecoration(
                color: day == DayKind.rest
                    ? World.night.deeper
                    : World.move.field,
                borderRadius: BorderRadiusDirectional.horizontal(
                  start: Radius.circular(i == 0 ? 22 : 8),
                  end: Radius.circular(i == 6 ? 22 : 8),
                ),
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: day == DayKind.rest ? World.night.ink : World.move.ink,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (text, weight) in [
                      (l.weekdaysShort[i], FontWeight.w400),
                      (
                        day == DayKind.rest ? '' : l.dayShort(day),
                        FontWeight.w800,
                      ),
                    ])
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(fontSize: 16, fontWeight: weight),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Every day of [program] with its exercises.
Future<void> lookAt(
  BuildContext context,
  Program program, {
  required String title,
}) {
  final l = AppLocalizations.of(context);
  return showSheet<void>(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final day in {...program.days}..remove(DayKind.rest)) ...[
          SectionLabel(l.dayName(day)),
          for (final item in program.listOf(day))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                l.listed([nameOf(l, item.exercise), planWords(l, item, 0)]),
                style: const TextStyle(fontSize: 19, height: 1.3),
              ),
            ),
        ],
      ],
    ),
    title: title,
  );
}

/// Six letters to give to somebody, and what they are for.
class CodeSheet extends StatelessWidget {
  final String code, note;

  /// What is sent with the code in it.
  final String Function(String code) message;

  const CodeSheet(
    this.code, {
    super.key,
    required this.note,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = '${code.substring(0, 3)} ${code.substring(3)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: code.split('').join(' '),
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              shown,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 76,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 20),
          child: Text(note, style: const TextStyle(fontSize: 19, height: 1.35)),
        ),
        BigButton(
          l.sendCode,
          onPressed: () {
            final box = context.findRenderObject()! as RenderBox;
            share.Share.share(
              message(shown),
              // Needed on an iPad.
              sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
            );
          },
        ),
      ],
    );
  }
}

/// What a goal is counted with.
const goalLooks = {
  GoalKind.water: (world: World.water, art: 'glass', step: 250, most: 6000),
  GoalKind.calories: (world: World.food, art: 'plate', step: 50, most: 6000),
  GoalKind.protein: (world: World.food, art: 'eggs', step: 5, most: 400),
  GoalKind.steps: (world: World.wine, art: 'steps', step: 500, most: 40000),
};

/// Listens to [People], also where it isn't provided.
class WithPeople extends StatelessWidget {
  final Widget Function(BuildContext context, People people) builder;

  const WithPeople(this.builder, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: People.instance,
    builder: (context, _) => builder(context, People.instance),
  );
}
