import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/parts.dart';
import '../../services/plus_service.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/progress.dart';
import '../../utils/request_sequencer.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../food/food_diary_screen.dart';
import '../habit_tracker/habit_grid_screen.dart';
import '../habit_tracker/mood_sleep_screen.dart';
import '../plus/ai_consent.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'body_screen.dart';
import 'days.dart';
import 'letter_screen.dart';
import 'steps_story.dart';
import 'week_columns.dart';

/// One thing that is counted every day.
typedef _Metric = ({
  World world,
  String art,
  String name,
  Map<String, double> days,
  String Function(double) show,
  double? goal,

  /// Opens the place where the day can be changed.
  (String, void Function(DateTime))? open,
});

/// A week in numbers, and what the person thinks of it.
class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key});

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  final _loads = RequestSequencer();

  /// How many weeks back.
  int _back = 0;
  Days? _days;
  String? _letter;

  /// Null until something is answered.
  ({Set<String> kept, String progress, String fatigue})? _said;

  /// Answers are saved one after another.
  Future<void> _saving = Future.value();

  DateTime get _today => addDays(DateTime.now(), 0);
  DateTime get _sunday => addDays(sundayOf(_today), -7 * _back);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watch<FitnessProvider>();
    context.watch<FoodProvider>();
    context.watch<WaterProvider>();
    _load();
  }

  Future<void> _load() async {
    final token = _loads.next();
    final sunday = _sunday;
    final fitness = context.read<FitnessProvider>();
    final days = await loadDays(addDays(sunday, -90), addDays(sunday, 6));
    await _saving;
    final said = await fitness.assessmentOf(sunday);
    if (!mounted || !_loads.isCurrent(token)) return;
    setState(() {
      _days = days;
      _said = said == null
          ? null
          : (
              kept: {
                if (said.sleepCommitted) 'sleep',
                if (said.caloriesCommitted) 'calories',
                if (said.fluidsCommitted) 'fluids',
                if (said.stepsCommitted) 'steps',
              },
              progress: said.progress,
              fatigue: said.fatigue,
            );
    });
  }

  void _go(int back) {
    HapticFeedback.selectionClick();
    setState(() {
      _back = back;
      _letter = null;
    });
    _load();
  }

  void _say({Set<String>? kept, String? progress, String? fatigue}) {
    final was = _said;
    final said = (
      kept: kept ?? was?.kept ?? const <String>{},
      progress: progress ?? was?.progress ?? 'no_progress',
      fatigue: fatigue ?? was?.fatigue ?? 'low',
    );
    setState(() => _said = said);
    final fitness = context.read<FitnessProvider>();
    final sunday = _sunday;
    _saving = _saving.then(
      (_) => fitness.saveAssessment(
        sunday,
        sleep: said.kept.contains('sleep'),
        calories: said.kept.contains('calories'),
        fluids: said.kept.contains('fluids'),
        steps: said.kept.contains('steps'),
        progress: said.progress,
        fatigue: said.fatigue,
      ),
    );
  }

  Future<void> _write(
    Map<String, String> numbers,
    Map<String, World> worlds,
  ) async {
    final l = AppLocalizations.of(context);
    if (_letter == null &&
        !await agreedToSend(
          context,
          what: 'week',
          explanation: l.aiConsentWeekBody,
        )) {
      return;
    }
    if (!mounted) return;
    final back = _back;
    open(
      context,
      LetterScreen(
        numbers: numbers,
        worlds: worlds,
        letter: _letter,
        onWritten: (letter) {
          // Another week may be open by now.
          if (mounted && back == _back) setState(() => _letter = letter);
        },
      ),
    );
  }

  String _hours(AppLocalizations l, double hours) =>
      l.duration(Duration(minutes: (hours * 60).round()));

  List<_Metric> _metrics(AppLocalizations l, Days days) {
    final habits = context.watch<HabitProvider>();
    final fitness = context.watch<FitnessProvider>();
    final water = context.watch<WaterProvider>();
    final shows = context.watch<Parts>().shows;
    final calories = fitness.macroTargets['calories'] ?? 0;
    return [
      if (shows(AppPart.habits))
        (
          world: World.done,
          art: 'plant',
          name: l.habits,
          days: {
            for (var i = -7; i < 7; i++)
              dateKey(addDays(_sunday, i)): ?habits.shareOf(
                addDays(_sunday, i),
              ),
          },
          show: (v) => '${(v * 100).round()}%',
          goal: null,
          open: (
            l.allHabits,
            (_) => open(context, const HabitGridScreen(month: true)),
          ),
        ),
      if (shows(AppPart.sleep))
        (
          world: World.calm,
          art: 'moon',
          name: l.sleep,
          days: _sleep(habits),
          show: (v) => _hours(l, v),
          goal: null,
          open: (
            l.moodAndSleep,
            (day) => open(context, MoodSleepScreen(selectedDate: day)),
          ),
        ),
      if (shows(AppPart.body))
        (
          world: World.wine,
          art: 'shoes',
          name: l.steps,
          days: days.steps,
          show: (v) => formatNumber(v),
          goal: fitness.stepGoal.toDouble(),
          open: (
            l.enterSteps,
            (day) => enterSteps(
              context,
              day,
              (_days?.steps[dateKey(day)] ?? 0).round(),
            ),
          ),
        ),
      if (shows(AppPart.water))
        (
          world: World.water,
          art: 'glass',
          name: l.water,
          days: days.water,
          show: (v) => '${formatNumber(v)} ${l.ml}',
          goal: water.dailyGoalMl.toDouble(),
          open: null,
        ),
      if (shows(AppPart.food))
        (
          world: World.food,
          art: 'kabsa',
          name: l.calories,
          days: days.calories,
          show: (v) => '${formatNumber(v)} ${l.kcal}',
          goal: calories > 0 ? calories : null,
          open: (l.foodDiary, _openFood),
        ),
    ];
  }

  Map<String, double> _sleep(HabitProvider habits) => {
    for (final MapEntry(:key, :value) in habits.allLogs.entries)
      if (value.sleepHours > 0) key: value.sleepHours,
  };

  Future<void> _openFood(DateTime day) async {
    final food = context.read<FoodProvider>();
    await food.setDate(day);
    if (!mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const FoodDiaryScreen()),
    );
    // Home shows the same diary.
    await food.setDate(null);
  }

  /// The average of this week and of the one before. Today is still going, so
  /// it would pull the average down.
  (double?, double?) _both(Map<String, double> days) => (
    averageBetween(
      days,
      _sunday,
      _back == 0 ? addDays(_today, -1) : addDays(_sunday, 6),
    ),
    averageBetween(days, addDays(_sunday, -7), addDays(_sunday, -1)),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final days = _days;
    return Scaffold(
      body: InWorld(
        World.night,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    TopIcon(
                      'back',
                      MaterialLocalizations.of(context).backButtonTooltip,
                      () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    TopTitle(l.yourWeek),
                  ],
                ),
              ),
              if (days != null)
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      32 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [_which(l), ..._numbers(l, days), ..._own(l)],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _which(AppLocalizations l) {
    final end = addDays(_sunday, 6);
    return Row(
      children: [
        TopIcon('back', l.previousWeek, () => _go(_back + 1)),
        Expanded(
          child: Semantics(
            header: true,
            liveRegion: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                switch (_back) {
                  0 => l.thisWeek,
                  1 => l.lastWeek,
                  _ => l.fromTo(l.shortMonthDay(_sunday), l.shortMonthDay(end)),
                },
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
        Visibility.maintain(
          visible: _back > 0,
          child: TopIcon(
            'chevron',
            l.nextWeek,
            () => _go(_back == 0 ? 0 : _back - 1),
          ),
        ),
      ],
    );
  }

  List<Widget> _numbers(AppLocalizations l, Days days) {
    final metrics = _metrics(l, days);
    final shows = context.watch<Parts>().shows;
    return [
      const SizedBox(height: 8),
      for (final (i, metric) in metrics.indexed) ...[
        if (i > 0) const SizedBox(height: 3),
        _band(l, metric, i == 0, i == metrics.length - 1),
      ],
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
        child: Text(
          l.dailyAverageNote,
          style: TextStyle(fontSize: 16, color: World.night.quiet),
        ),
      ),
      if (context.watch<PlusService>().locked &&
          metrics.any((m) => _both(m.days).$2 != null)) ...[
        const SizedBox(height: 16),
        PlusRow(l.besideWeekBefore, l.besideWeekBeforeNote),
      ],
      if (context.watch<PlusService>().hasAi &&
          metrics.any((m) => _both(m.days).$1 != null)) ...[
        const SizedBox(height: 16),
        BigButton(
          _letter == null ? l.writeLetter : l.readLetter,
          quiet: true,
          color: World.calm.field,
          ink: World.calm.ink,
          onPressed: () {
            final numbers = <String, String>{}, worlds = <String, World>{};
            for (final m in metrics) {
              final (now, before) = _both(m.days);
              for (final (week, value) in [
                (l.thisWeek, now),
                (l.lastWeek, before),
              ]) {
                if (value == null) continue;
                final shown = numbers['${m.name} ($week)'] = m.show(value);
                worlds.putIfAbsent(shown, () => m.world);
              }
            }
            _write(numbers, worlds);
          },
        ),
      ],
      if (_back == 0 && shows(AppPart.sleep) && shows(AppPart.body)) ...[
        SectionLabel(l.whatWeNoticed),
        Panel(
          child: Text(
            _pattern(l, days),
            style: const TextStyle(fontSize: 20, height: 1.35),
          ),
        ),
      ],
    ];
  }

  String _pattern(AppLocalizations l, Days days) =>
      switch (sleepAfterActiveDays(
        days.steps,
        _sleep(context.watch<HabitProvider>()),
      )) {
        null => l.patternNeedsData(nightsToCompare),
        0 => l.noPattern,
        final more when more > 0 => l.moreSleepOnActiveDays(_hours(l, more)),
        final less => l.lessSleepOnActiveDays(_hours(l, -less)),
      };

  Widget _band(AppLocalizations l, _Metric metric, bool first, bool last) {
    final (now, before) = _both(metric.days);
    // Large text needs the whole width.
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    final number = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        now == null ? '–' : metric.show(now),
        style: const TextStyle(
          fontSize: 30,
          height: 1.1,
          fontWeight: FontWeight.w800,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
    final small = before == null || PlusService.instance.locked
        ? null
        : l.weekBefore(metric.show(before));
    return InWorld(
      metric.world,
      paint: false,
      child: Builder(
        builder: (context) => Material(
          color: metric.world.field,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? 26 : 8),
            bottom: Radius.circular(last ? 26 : 8),
          ),
          clipBehavior: Clip.antiAlias,
          textStyle: DefaultTextStyle.of(context).style,
          child: InkWell(
            onTap: () => _show(l, metric),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 88),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    ObjectArt(metric.art, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            metric.name,
                            style: const TextStyle(
                              fontSize: 21,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (large) number,
                          if (small != null)
                            Text(
                              small,
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.25,
                                color: metric.world.quiet,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!large) ...[
                      const SizedBox(width: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: number,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The seven days of one band.
  Future<void> _show(AppLocalizations l, _Metric metric) async {
    final sunday = _sunday;
    final values = [
      for (var i = 0; i < 7; i++) metric.days[dateKey(addDays(sunday, i))],
    ];
    final today = _today;
    var at = _back == 0 ? today.weekday % 7 : 6;
    String say(int i) {
      final date = addDays(sunday, i);
      final day = l.onDay(date, today: isSameDay(date, today));
      return switch (values[i]) {
        null => l.nothingLogged(day),
        final v => l.valueDay(metric.show(v), day),
      };
    }

    final go = await showSheet<DateTime>(
      context,
      StatefulBuilder(
        builder: (sheet, change) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
              child: Text(
                say(at),
                style: const TextStyle(fontSize: 21, height: 1.3),
              ),
            ),
            SizedBox(
              height: 250,
              child: WeekColumns(
                sunday: sunday,
                values: values,
                goal: metric.goal,
                goalLabel: metric.goal == null
                    ? null
                    : metric.show(metric.goal!),
                max: metric.world == World.done ? 1 : null,
                full: metric.world == World.done ? (v) => v >= 1 : null,
                selected: at,
                onSelect: (i) => change(() => at = i),
                say: say,
              ),
            ),
            if (metric.open case (final label, _)) ...[
              const SizedBox(height: 16),
              BigButton(
                label,
                onPressed: () => Navigator.pop(sheet, addDays(sunday, at)),
              ),
            ],
          ],
        ),
      ),
      title: metric.name,
      world: metric.world,
    );
    if (go != null && mounted) metric.open!.$2(go);
  }

  // ── What the person says ──

  List<Widget> _own(AppLocalizations l) {
    final said = _said;
    Widget choices(Iterable<(String, bool, VoidCallback)> all) => Row(
      children: [
        for (final (i, (label, selected, onTap)) in all.indexed) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Choice(label: label, selected: selected, onTap: onTap),
          ),
        ],
      ],
    );
    final kept = said?.kept ?? const <String>{};
    final shows = context.watch<Parts>().shows;
    final asked = [
      if (shows(AppPart.sleep)) ('sleep', l.sleep),
      if (shows(AppPart.food)) ('calories', l.food),
      if (shows(AppPart.water)) ('fluids', l.water),
      if (shows(AppPart.body)) ('steps', l.steps),
    ];
    return [
      if (asked.isNotEmpty) ...[
        SectionLabel(l.whatYouKept),
        choices([
          for (final (key, label) in asked)
            (
              label,
              kept.contains(key),
              () => _say(
                kept: kept.contains(key)
                    ? ({...kept}..remove(key))
                    : {...kept, key},
              ),
            ),
        ]),
      ],
      SectionLabel(l.howStrong),
      choices([
        for (final (key, label) in [
          ('no_progress', l.noProgress),
          ('slight', l.slightProgress),
          ('normal', l.normalProgress),
          ('historic', l.historicProgress),
        ])
          (label, said?.progress == key, () => _say(progress: key)),
      ]),
      SectionLabel(l.howTired),
      choices([
        for (final (key, label) in [
          ('low', l.low),
          ('medium', l.medium),
          ('high', l.high),
        ])
          (label, said?.fatigue == key, () => _say(fatigue: key)),
      ]),
      if (shows(AppPart.body)) ...[
        const SizedBox(height: 24),
        Panel.rows(
          children: [
            ItemRow(
              art: 'tape',
              title: l.body,
              subtitle: l.listed([l.measures, l.photos]),
              onTap: () =>
                  open(context, BodyScreen(week: _back == 0 ? null : _sunday)),
            ),
          ],
        ),
      ],
    ];
  }
}
