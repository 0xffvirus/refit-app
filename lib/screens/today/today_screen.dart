import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../models/habit.dart';
import '../../models/program.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/parts.dart';
import '../../services/people.dart';
import '../../services/plus_service.dart';
import '../../utils/dates.dart';
import '../../utils/dishes.dart';
import '../../utils/exercises.dart';
import '../../utils/food_art.dart';
import '../../utils/habit_icons.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/day_bar.dart';
import '../../widgets/dock.dart';
import '../../widgets/ui.dart';
import '../coach/coach_screen.dart';
import '../coach/helping_screen.dart';
import '../fasting/fasting_settings_screen.dart';
import '../food/add_food_screen.dart';
import '../habit_tracker/habit_editor_screen.dart';
import '../place/place_screen.dart';
import '../progress/plan_screen.dart';
import '../settings/settings_screen.dart';
import '../water_tracker/water_tracking_screen.dart' show vesselFor;
import '../workout/live_screen.dart';
import '../workout/new_program_screen.dart';
import 'ask.dart';
import 'ask_card.dart';
import 'day_sheet.dart';
import 'party_screen.dart';
import 'rest_card.dart';

/// The meals Home asks about.
const _meals = ['breakfast', 'lunch', 'dinner', 'iftar'];

/// The day of the program that [now] has, as long as it is not done. Null on a
/// day of rest.
DayKind? _training(WorkoutProvider workouts, DateTime now) =>
    switch (workouts.program?.on(now)) {
      null || DayKind.rest => null,
      final kind => workouts.finishedOn(now) == null ? kind : null,
    };

/// Home: the pet asks one thing at a time. The bar at the top opens the whole
/// day.
class TodayScreen extends StatefulWidget {
  final DateTime Function() clock;

  /// Told which world shows behind the dock.
  final ValueNotifier<World>? under;

  const TodayScreen({super.key, this.clock = DateTime.now, this.under});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

typedef _Card = ({int key, Ask ask, AskFace face, bool returning});

class _TodayScreenState extends State<TodayScreen> {
  static const _promptKey = 'ramadan_prompt_dismissed';
  static const _partyKey = 'day_done_shown';

  late final Timer _minute;
  bool _ramadan = false;

  /// There is another number to eat by.
  bool _news = false;

  /// Put off: when to ask again, or null for not today.
  final _again = <String, DateTime?>{};
  String _day = '';

  Map<String, List<Food>> _usual = const {};

  _Card? _card;
  final _leaving = <_Card>[];
  int _keys = 0;

  /// While he does something with you, the card stays whatever changes.
  bool _busy = false;

  /// The last day that ended with his cards. Null until it has been read.
  String? _partied;

  /// Said once the card has gone.
  ({String text, VoidCallback undo})? _said;

  @override
  void initState() {
    super.initState();
    _minute = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
    People.instance.addListener(_peopleSaid);
    _checkRamadan();
    _checkPlan();
    _loadUsual();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => _partied = prefs.getString(_partyKey) ?? '');
    });
  }

  @override
  void dispose() {
    _minute.cancel();
    People.instance.removeListener(_peopleSaid);
    super.dispose();
  }

  void _peopleSaid() => setState(() {});

  /// The last habit of the day is done: once a day, and only when Home is what
  /// is looked at.
  Future<void> _party(String day) async {
    if (!mounted || _partied == day) return;
    _partied = day;
    Navigator.push(context, PartyScreen.route());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_partyKey, day);
  }

  /// He looks up first, and then you are at his place.
  Future<void> _visit() async {
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(const Duration(milliseconds: 420));
    }
    if (mounted && ModalRoute.of(context)!.isCurrent) {
      open(context, PlaceScreen(clock: widget.clock));
    }
  }

  /// Offers fasting mode once a year, shortly before Ramadan.
  Future<void> _checkRamadan() async {
    final now = widget.clock();
    if (!FastingService.ramadanIsNear(now)) return;
    final prefs = await SharedPreferences.getInstance();
    final last = DateTime.tryParse(prefs.getString(_promptKey) ?? '');
    if (!mounted || last != null && now.difference(last).inDays < 60) return;
    setState(() => _ramadan = true);
  }

  /// Once a week, for who has Plus.
  Future<void> _checkPlan() async {
    if (PlusService.instance.locked) return;
    final news = await planHasNews(
      context.read<FitnessProvider>(),
      addDays(widget.clock(), 0),
    );
    if (mounted && news) setState(() => _news = true);
  }

  Future<void> _dismissPlan() async {
    setState(() => _news = false);
    await planSeen(addDays(widget.clock(), 0));
  }

  Future<void> _dismissRamadan() async {
    setState(() => _ramadan = false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_promptKey, dateKey(widget.clock()));
  }

  /// The three foods offered for each meal: what is eaten most, then dishes
  /// that are common at that hour.
  Future<void> _loadUsual() async {
    final usual = <String, List<Food>>{};
    for (final meal in _meals) {
      usual[meal] = await DatabaseService().fetchKnownFoods(
        meal: meal,
        limit: 3,
      );
    }
    if (mounted) setState(() => _usual = usual);
  }

  List<Food> _foodsFor(String meal, AppLocalizations l) {
    return withUsual(_usual[meal] ?? const [], meal, arabic: l.isArabic);
  }

  // ── What to ask ──

  DayPlan _plan(DateTime now, DateTime today) {
    final habits = context.read<HabitProvider>();
    final water = context.read<WaterProvider>();
    final food = context.read<FoodProvider>();
    final fasting = context.read<FastingService>();
    final workouts = context.read<WorkoutProvider>();
    final shows = context.read<Parts>().shows;
    final workout = shows(AppPart.workout) && _training(workouts, now) != null;
    return planDay(
      now: now,
      today: today,
      iftar: fasting.isFastDay(today) ? fasting.timesFor(today).iftar : null,
      hasHabits: habits.habits.isNotEmpty || !shows(AppPart.habits),
      undone: [
        if (shows(AppPart.habits))
          for (final h in habits.habitsFor(today))
            // The workout itself is the better question.
            if (habits.isLeftOn(h, today) && !(workout && h.icon == 'gym')) h,
      ],
      needsWater: shows(AppPart.water) && water.totalMl < water.dailyGoalMl,
      // Another day may be open in the food diary.
      mealsLogged: shows(AppPart.food) && isSameDay(food.date, today)
          ? {for (final e in food.entries) e.meal}
          : _meals.toSet(),
      letter: People.instance.hasPost,
      ramadan: _ramadan && !fasting.ramadan && shows(AppPart.fasting),
      plan: _news && !PlusService.instance.locked && shows(AppPart.food),
      // Who never said that they train is not asked to.
      week:
          shows(AppPart.workout) &&
          context.read<Parts>().chosen &&
          workouts.loaded &&
          workouts.program == null,
      workout: workout,
      again: _again,
    );
  }

  AskFace _face(Ask ask, AppLocalizations l, DateTime today) {
    switch (ask.kind) {
      case AskKind.letter:
        final people = People.instance;
        return AskFace(
          world: World.move,
          question: people.coachWrote
              ? l.coachWrote(people.mine!.coach!.name)
              : l.someoneWrote,
          yes: l.readIt,
          later: l.later,
          options: const [
            (art: 'letter', size: 1, name: '', note: '', yes: ''),
          ],
        );
      case AskKind.ramadan:
        return AskFace(
          world: World.wine,
          question: l.ramadanNear,
          note: l.ramadanNearBody,
          yes: l.setUp,
          later: l.notNow,
          options: const [
            (art: 'mosque', size: 1, name: '', note: '', yes: ''),
          ],
          sacred: true,
          throwable: false,
        );
      case AskKind.plan:
        return AskFace(
          world: World.food,
          question: l.askPlan,
          note: l.askPlanBody,
          yes: l.seeIt,
          later: l.notNow,
          options: const [(art: 'plate', size: 1, name: '', note: '', yes: '')],
          throwable: false,
        );
      case AskKind.start:
        return AskFace(
          world: World.calm,
          question: l.askStart,
          note: l.askStartBody,
          yes: l.pickHabit,
          later: l.later,
          options: const [(art: 'plant', size: 1, name: '', note: '', yes: '')],
          throwable: false,
        );
      case AskKind.week:
        return AskFace(
          world: World.move,
          question: l.makeYourWeek,
          note: l.makeYourWeekNote,
          yes: l.start,
          later: l.later,
          options: const [
            (art: 'dumbbell', size: 1, name: '', note: '', yes: ''),
          ],
          throwable: false,
        );
      case AskKind.workout:
        final workouts = context.read<WorkoutProvider>();
        // Brought back by Undo it may have been done by now.
        final kind = _training(workouts, widget.clock()) ?? DayKind.full;
        final items = workouts.program?.listOf(kind) ?? const [];
        return AskFace(
          world: World.move,
          question: l.askWorkout(kind),
          note: items.isEmpty
              ? ''
              : l.workoutAhead(
                  items.length,
                  exerciseName(items.first.exercise, arabic: l.isArabic),
                ),
          yes: workouts.active == null ? l.start : l.resume,
          later: l.later,
          options: const [
            (art: 'dumbbell', size: 1, name: '', note: '', yes: ''),
          ],
          throwable: false,
        );
      case AskKind.water:
        final water = context.read<WaterProvider>();
        final left = formatNumber(water.dailyGoalMl - water.totalMl);
        return AskFace(
          world: World.water,
          question: l.askWater,
          yes: l.yesPlain,
          later: l.later,
          deed: Deed.drink,
          options: [
            for (final (ml, size) in const [
              (200, .95),
              (330, 1.05),
              (600, 1.15),
            ])
              (
                art: vesselFor(ml),
                size: size,
                name: l.mlAmount(ml),
                note: l.mlToGoToday(left),
                yes: l.yes(l.mlAmount(ml)),
              ),
          ],
        );
      case AskKind.meal:
        return AskFace(
          world: World.food,
          question: l.askMeal(ask.meal!),
          yes: l.yesPlain,
          later: l.somethingElse,
          deed: Deed.eat,
          options: [
            for (final f in _foodsFor(ask.meal!, l))
              (
                art: foodArt(f.name),
                size: 1.1,
                name: f.name,
                note:
                    '${f.name}${l.isArabic ? '،' : ','} '
                    '${formatNumber(f.calories)} ${l.kcal}',
                yes: l.yesPlain,
              ),
          ],
        );
      case AskKind.habit:
        final habit = ask.habit!;
        final provider = context.read<HabitProvider>();
        final streak = provider.streaks[habit.id] ?? 0;
        final amount = provider.amountOn(habit.id, today);
        final sacred = isPrayer(habit.icon, habit.name);
        final art = habitArt(habit.icon, habit.name);
        return AskFace(
          world: habitWorld(habit),
          question: l.askHabit(habit.name),
          note: [
            if (amount > 0) l.amountOf(amount, habit.target, habit.unit),
            if (habit.isWeekly)
              l.timesThisWeek(
                provider.timesInWeek(habit.id, today),
                habit.weeklyTarget,
              )
            else if (streak > 1)
              l.streakDays(streak),
          ].join(' · '),
          yes: habit.target > 1
              ? l.yes(l.amount(habit.target, habit.unit))
              : l.yesDone,
          later: l.later,
          options: [(art: art, size: 1, name: '', note: '', yes: '')],
          deed: switch (art) {
            'dumbbell' => Deed.gym,
            'shoes' => Deed.run,
            'bookOpen' || 'book' => Deed.read,
            _ => Deed.cheer,
          },
          sacred: sacred,
        );
    }
  }

  // ── Answers ──

  Future<Answer?> _yes(Ask ask, int option) async {
    final l = AppLocalizations.of(context);
    final today = context.read<HabitProvider>().today;
    switch (ask.kind) {
      case AskKind.letter:
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => People.instance.coachWrote
                ? const CoachScreen()
                : const HelpingScreen(),
          ),
        );
        return null;
      case AskKind.ramadan:
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const FastingSettingsScreen()),
        );
        return null;
      case AskKind.plan:
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const PlanScreen()),
        );
        if (mounted) await _dismissPlan();
        return null;
      case AskKind.start:
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const HabitEditorScreen()),
        );
        return null;
      case AskKind.week:
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const NewProgramScreen()),
        );
        return null;
      case AskKind.workout:
        await openWorkout(context);
        return null;
      case AskKind.water:
        final water = context.read<WaterProvider>();
        final ml = const [200, 330, 600][option];
        final known = {for (final e in water.entries) e.id};
        await water.addWater(ml);
        final added = [
          for (final e in water.entries)
            if (!known.contains(e.id)) e,
        ];
        _again[ask.id] = askAgainAt(widget.clock(), minutes: 90);
        _said = (
          text: l.waterLogged(ml),
          undo: () async {
            for (final e in added) {
              await water.removeEntry(e.id);
            }
            _bringBack(ask);
          },
        );
        return (
          big: formatNumber(water.totalMl),
          small: l.ofMl(formatNumber(water.dailyGoalMl)),
        );
      case AskKind.meal:
        final provider = context.read<FoodProvider>();
        final target =
            context.read<FitnessProvider>().macroTargets['calories'] ?? 0;
        final food = _foodsFor(ask.meal!, l)[option];
        final entry = await provider.add(food, meal: ask.meal!);
        _said = (
          text: l.logged(food.name),
          undo: () async {
            await provider.remove(entry);
            _bringBack(ask);
          },
        );
        return (
          big: formatNumber(provider.total.calories),
          small: target > 0 ? l.ofKcal(formatNumber(target)) : l.kcalToday,
        );
      case AskKind.habit:
        final provider = context.read<HabitProvider>();
        final habit = ask.habit!;
        final before = provider.amountOn(habit.id, today);
        await provider.setAmount(habit, today, habit.target);
        _said = (
          text: l.habitLogged(habit.name),
          undo: () async {
            await provider.setAmount(habit, today, before);
            _bringBack(ask);
          },
        );
        if (habit.isWeekly) {
          return (
            big: l.doneOf(
              provider.timesInWeek(habit.id, today),
              habit.weeklyTarget,
            ),
            small: l.thisWeekSmall,
          );
        }
        final streak = max(1, provider.streaks[habit.id] ?? 1);
        return (
          big: l.dayCount(streak),
          small: streak == 1 ? l.goodStart : l.inARow,
        );
    }
  }

  void _later(Ask ask) {
    final l = AppLocalizations.of(context);
    if (ask.kind == AskKind.ramadan) {
      _dismissRamadan();
      return;
    }
    if (ask.kind == AskKind.plan) {
      _dismissPlan();
      return;
    }
    if (ask.kind == AskKind.meal) {
      _again[ask.id] = askAgainAt(widget.clock());
      open(context, const AddFoodScreen());
      return;
    }
    final at = _again[ask.id] = askAgainAt(widget.clock());
    _said = (
      text: at == null ? l.skippedToday : l.askedAgainAt(clockTime(at)),
      undo: () => _bringBack(ask),
    );
  }

  /// Undo: the card comes back with its question.
  void _bringBack(Ask ask) {
    if (!mounted) return;
    setState(() {
      _again[ask.id] = widget.clock();
      _busy = false;
      _card = _deal(ask, returning: true);
    });
  }

  /// Asks about something from the list of what comes later.
  void _askNow(Ask ask) => setState(() {
    _again[ask.id] = widget.clock();
    _card = _deal(ask);
  });

  _Card _deal(Ask ask, {bool returning = false}) => (
    key: _keys++,
    ask: ask,
    face: _face(
      ask,
      AppLocalizations.of(context),
      context.read<HabitProvider>().today,
    ),
    returning: returning,
  );

  void _onLeaving(_Card card) {
    final said = _said;
    _said = null;
    setState(() {
      _leaving.add(card);
      _card = null;
      _busy = false;
    });
    if (said != null) showMessage(context, said.text, onUndo: said.undo);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final habits = context.watch<HabitProvider>();
    final water = context.watch<WaterProvider>();
    final food = context.watch<FoodProvider>();
    final workouts = context.watch<WorkoutProvider>();
    final shows = context.watch<Parts>().shows;
    context.watch<FastingService>();
    final now = widget.clock();
    final today = FastingService.instance.dayOf(now);
    final ready = habits.loaded && water.initialized && food.loaded;

    if (_day != dateKey(today)) {
      _day = dateKey(today);
      _again.clear();
    }

    final plan = ready ? _plan(now, today) : null;
    if (plan != null && !_busy) {
      // Keep asking the same thing for as long as it makes sense.
      final shown = _card;
      final still = plan.now.any((a) => a.id == shown?.ask.id);
      if (shown != null && still) {
        _card = (
          key: shown.key,
          ask: shown.ask,
          face: _face(shown.ask, l, today),
          returning: shown.returning,
        );
      } else {
        _card = plan.now.isEmpty ? null : _deal(plan.now.first);
      }
    }
    final card = _card;
    final next = plan?.now.where((a) => a.id != card?.ask.id).firstOrNull;
    final nextFace = next == null ? null : _face(next, l, today);
    final goals = [
      if (shows(AppPart.habits))
        habits.habits.isNotEmpty &&
            habits.habitsFor(today).every((h) => !habits.isLeftOn(h, today)),
      if (shows(AppPart.water)) water.goalReached,
      if (shows(AppPart.workout))
        if (workouts.finishedOn(now) != null)
          true
        else if (_training(workouts, now) != null)
          false,
    ];
    final done = ready && goals.isNotEmpty && goals.every((reached) => reached);
    final resting = card == null && ready;
    if (ready &&
        _partied != null &&
        _partied != _day &&
        !_busy &&
        _leaving.isEmpty &&
        shows(AppPart.habits) &&
        habits.isDayDone(today) &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.of(context)!.isCurrent) {
      final day = _day;
      WidgetsBinding.instance.addPostFrameCallback((_) => _party(day));
    }
    final world =
        card?.face.world ?? (resting && done ? World.done : World.night);
    final under = card == null ? World.night : nextFace?.world ?? World.night;
    if (widget.under case final tint? when tint.value != under) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) tint.value = under;
      });
    }

    final safe = MediaQuery.viewPaddingOf(context).top;
    final barTop = max(safe + 6, 16.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: under.field,
        body: LayoutBuilder(
          builder: (context, box) {
            final cardHeight = box.maxHeight - Dock.spaceOf(context) - 48;
            Widget place(_Card c, {required bool live}) => Positioned(
              key: ValueKey(c.key),
              left: 0,
              right: 0,
              top: 0,
              height: cardHeight,
              child: IgnorePointer(
                ignoring: !live,
                child: ExcludeSemantics(
                  excluding: !live,
                  child: AskCard(
                    face: c.face,
                    returning: c.returning,
                    sleepy: isLate(now),
                    top: barTop + 62,
                    onYes: (option) => _yes(c.ask, option),
                    onLater: () => _later(c.ask),
                    onBusy: () => _busy = true,
                    onPet: _visit,
                    onKept: () => setState(() => _busy = false),
                    onLeaving: () => _onLeaving(c),
                    onGone: () => setState(
                      () => _leaving.removeWhere((x) => x.key == c.key),
                    ),
                  ),
                ),
              ),
            );
            return Stack(
              children: [
                if (resting)
                  Positioned.fill(
                    key: const ValueKey('rest'),
                    child: RestCard(
                      done: done,
                      later: plan!.later,
                      top: barTop + 62,
                      label: (ask) => _face(ask, l, today),
                      onPick: _askNow,
                      onPet: _visit,
                      now: now,
                    ),
                  ),
                if (card != null)
                  Positioned(
                    key: const ValueKey('under'),
                    left: 0,
                    right: 0,
                    top: cardHeight,
                    height: 58,
                    child: InWorld(
                      under,
                      child: _Next(
                        text: nextFace?.question ?? l.thenFree,
                        onTap: next == null || _busy
                            ? null
                            : () => setState(() => _card = _deal(next)),
                      ),
                    ),
                  ),
                if (card != null) place(card, live: true),
                for (final c in _leaving) place(c, live: false),
                Positioned(
                  key: const ValueKey('bar'),
                  left: 16,
                  right: 16,
                  top: barTop,
                  child: InWorld(
                    world,
                    paint: false,
                    child: _DayBar(clock: widget.clock),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Next extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;

  const _Next({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 25,
            height: 1.25,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

/// What was done so far, a bar for each part, which opens the whole day. The
/// settings are beside it.
class _DayBar extends StatelessWidget {
  /// More would be too narrow to read.
  static const _most = 3;

  final DateTime Function() clock;

  const _DayBar({required this.clock});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = World.of(context);
    final shows = context.watch<Parts>().shows;
    final water = context.watch<WaterProvider>();
    final food = context.watch<FoodProvider>();
    final habits = context.watch<HabitProvider>();
    final workouts = context.watch<WorkoutProvider>();
    final fitness = context.watch<FitnessProvider>();
    final target = fitness.macroTargets['calories'] ?? 0;
    final today = habits.today;
    final List<Habit> due = habits.habitsFor(today);
    final done = habits.completedCountForDate(today);
    final sunday = sundayOf(clock());
    final trained = [
      for (var d = 0; d < 7; d++)
        if (workouts.finishedOn(addDays(sunday, d)) != null) d,
    ].length;
    final planned =
        workouts.program?.days.where((d) => d != DayKind.rest).length ?? 0;
    final bars = <({double value, String text, String said, World world})>[
      if (shows(AppPart.water))
        (
          value: water.percentage,
          text: '${formatNumber(water.totalMl)} ${l.ml}',
          said: '${l.water} ${l.mlAmount(water.totalMl)}',
          world: World.water,
        ),
      if (shows(AppPart.food))
        (
          value: target > 0 ? food.total.calories / target : 0,
          text: '${formatNumber(food.total.calories)} ${l.kcal}',
          said: '${l.food} ${formatNumber(food.total.calories)} ${l.kcal}',
          world: World.food,
        ),
      if (shows(AppPart.habits))
        (
          value: due.isEmpty ? 0 : done / due.length,
          text: due.isEmpty ? l.habits : l.doneOf(done, due.length),
          said: '${l.habits} ${l.doneOf(done, due.length)}',
          world: World.done,
        ),
      if (shows(AppPart.workout))
        (
          value: planned == 0 ? 0 : trained / planned,
          text: planned == 0 ? l.workout : l.timesThisWeek(trained, planned),
          said:
              '${l.workout} '
              '${planned == 0 ? '' : l.timesThisWeek(trained, planned)}',
          world: World.move,
        ),
      if (shows(AppPart.body))
        (
          value: fitness.todaySteps / max(1, fitness.stepGoal),
          text: '${formatNumber(fitness.todaySteps)} ${l.step}',
          said: '${formatNumber(fitness.todaySteps)} ${l.step}',
          world: World.calm,
        ),
    ].take(_most).toList();
    return Row(
      children: [
        Expanded(
          child: Pressable(
            label: [
              l.seeWholeDay,
              l.listed(bars.map((b) => b.said)),
            ].join('. '),
            onTap: () => showDaySheet(context, clock: clock),
            child: Row(
              children: [
                for (final (i, bar) in bars.indexed) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    // Longer words get more of the room.
                    flex: bar.text.length + 6,
                    child: FillBar(
                      value: bar.value,
                      text: bar.text,
                      world: bar.world,
                      radius: BorderRadiusDirectional.horizontal(
                        start: Radius.circular(i == 0 ? 18 : 6),
                        end: Radius.circular(i == bars.length - 1 ? 18 : 6),
                      ),
                    ),
                  ),
                ],
                // The day still opens when nothing in it has a bar.
                if (bars.isEmpty)
                  Expanded(
                    child: FillBar(
                      value: 0,
                      text: l.seeWholeDay,
                      world: world,
                      radius: BorderRadius.circular(18),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Pressable(
          label: l.settings,
          radius: 18,
          onTap: () => open(context, const SettingsScreen()),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: world.isDark ? world.deep : world.ink,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: AppIcon(
                'settings',
                size: 25,
                color: world.isDark ? world.ink : world.field,
                hole: world.isDark ? world.deep : world.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
