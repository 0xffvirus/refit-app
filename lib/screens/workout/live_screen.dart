import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../art/drawing.dart';
import '../../figure/figure.dart';
import '../../figure/lifts.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../models/workout.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/workout_provider.dart';
import '../../services/live_activity.dart';
import '../../services/notification_service.dart';
import '../../services/plus_service.dart';
import '../../services/sounds.dart';
import '../../utils/app_theme.dart';
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import 'done_screen.dart';
import 'exercise_screen.dart';
import 'library_screen.dart';
import 'plates_sheet.dart';
import 'sets_sheet.dart';
import 'workout_bits.dart';

/// Carries on with the workout that is going. Without one it starts [items],
/// or what the program has for today if that is still to do. Goes to
/// [exercise] first when it is given.
Future<void> openWorkout(
  BuildContext context, {
  DayKind? day,
  List<PlanItem>? items,
  String? exercise,
}) async {
  final provider = context.read<WorkoutProvider>();
  if (provider.active == null) {
    final now = DateTime.now();
    final program = provider.program;
    if (items == null && provider.finishedOn(now) == null) {
      final today = program?.on(now);
      if (today != DayKind.rest) day = today;
    }
    await provider.start(
      day: day,
      items: items ?? (day == null ? const [] : program!.listOf(day)),
    );
  }
  if (context.mounted) open(context, LiveScreen(exercise: exercise));
}

enum _Phase { set, rest, record, paused, next }

/// The workout that is going, one set at a time.
class LiveScreen extends StatefulWidget {
  final String? exercise;

  const LiveScreen({super.key, this.exercise});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  static const _barKey = 'bar_weight';

  late final _provider = context.read<WorkoutProvider>();
  late final Timer _timer;
  final _pet = Pet(x: 0, y: 0, instead: 'glass');

  /// Which of the exercises is being done. Null when all of them are.
  int? _at;
  double _weight = 0;
  int _reps = 0;

  /// The first of the seven buttons.
  int _from = 1;

  /// One for each lift that came by. The one before is still fading out when
  /// the next comes, so none is thrown away on the way.
  final _players = <Lift, LiftPlayer>{};

  /// Since when an exercise is being held.
  DateTime? _holding;
  ({WorkoutSet set, WorkoutSet was})? _record;
  bool _busy = false;
  double _bar = bars.first;

  /// What the lock screen shows, if anything.
  LiveRest? _live;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    SharedPreferences.getInstance().then((prefs) {
      final bar = prefs.getDouble(_barKey);
      if (bar == null || !mounted) return;
      // The units may have changed since.
      final near = bars.reduce(
        (a, b) => (b - bar).abs() < (a - bar).abs() ? b : a,
      );
      setState(() => _bar = near);
    });
    final workout = _provider.active;
    if (workout == null) return;
    final items = _provider.itemsOf(workout);
    final wanted = items.indexWhere((i) => i.exercise == widget.exercise);
    _go(wanted >= 0 ? wanted : _nextAfterLast(workout, items));
    if (_provider.rest != null) _sit();
    _provider.addListener(_tell);
    LiveActivity.instance.listen(_answer);
  }

  @override
  void dispose() {
    _provider.removeListener(_tell);
    LiveActivity.instance.listen(null);
    _hide();
    _timer.cancel();
    _pet.dispose();
    for (final player in _players.values) {
      player.dispose();
    }
    super.dispose();
  }

  /// The lock screen offers what is chosen here.
  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _tell();
  }

  /// Keeps the lock screen up to date from the first rest on.
  void _tell() {
    final workout = _provider.active, rest = _provider.rest;
    if (_busy || !mounted || rest == null && _live == null) return;
    final items = workout == null ? const [] : _provider.itemsOf(workout);
    if (workout == null || _provider.paused || (_at ?? 99) >= items.length) {
      return _hide();
    }
    final l = AppLocalizations.of(context);
    final exercise = items[_at!].exercise;
    final set = setWords(l, exercise, _weight, _reps);
    final live = (
      ends: rest?.ends,
      total: rest?.total ?? Duration.zero,
      exercise: nameOf(l, exercise),
      next: l.thenSet(_provider.doneIn(workout, exercise) + 1),
      set: set,
      done: l.listed([l.done, set]),
    );
    if (live == _live) return;
    _live = live;
    LiveActivity.instance.rest(live, arabic: l.isArabic);
  }

  void _hide() {
    if (_live == null) return;
    _live = null;
    LiveActivity.instance.endRest();
  }

  /// A button on the lock screen.
  Future<void> _answer(String answer) async {
    switch (answer) {
      case 'less':
        _provider.addRest(-15);
      case 'more':
        _provider.addRest(15);
      case 'skip':
        _provider.setRest(0);
      case 'done':
        final workout = _provider.active;
        if (workout == null || _at == null || _provider.paused) return _hide();
        // A second tap, before the card showed the next rest.
        if (_provider.rest != null && _provider.restLeft > Duration.zero) {
          return;
        }
        _provider.setRest(0);
        await _done(workout, _provider.itemsOf(workout));
    }
  }

  int? _nextAfterLast(Workout workout, List<PlanItem> items) {
    int done(PlanItem i) => _provider.doneIn(workout, i.exercise);
    final last = _provider.setsOf(workout.id).lastOrNull?.exercise;
    final at = items.indexWhere((i) => i.exercise == last);
    if (at >= 0) return nextSet(items, at, done)?.at;
    return items.isEmpty ? null : 0;
  }

  void _tick() {
    if (_provider.rest != null &&
        !_provider.paused &&
        _provider.restLeft == Duration.zero) {
      HapticFeedback.heavyImpact();
      Sounds.play(Sound.rest);
      _provider.setRest(0);
    }
    if (_provider.rest != null || _holding != null) setState(() {});
  }

  /// Turns to the exercise at [at], with the numbers to offer for it.
  void _go(int? at) {
    _at = at;
    _holding = null;
    final workout = _provider.active;
    if (at == null || workout == null) return;
    final item = _provider.itemsOf(workout)[at];
    final offer = _provider.offer(workout, item, next: _suggests);
    _weight = offer.weight;
    _setReps(offer.reps);
  }

  /// Whether he says what to lift, or only what it was last time.
  bool get _suggests => !PlusService.instance.locked;

  void _setReps(int reps) {
    _reps = reps;
    _from = max(1, reps - 3);
  }

  int get _held => DateTime.now().difference(_holding!).inSeconds;

  void _sit() {
    _pet
      ..be(Habitually.sit)
      ..act(PetAct.drink);
  }

  Future<void> _done(Workout workout, List<PlanItem> items) async {
    if (_busy) return;
    _busy = true;
    final at = _at!, item = items[at];
    final reps = _holding == null ? _reps : max(1, _held);
    final set = await _provider.addSet(
      workout,
      exercise: item.exercise,
      weight: _weight,
      reps: reps,
    );
    _busy = false;
    if (!mounted) return;
    final record = _provider.isRecord(set);
    record ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
    if (!record) Sounds.play(Sound.done);
    final next = nextSet(
      _provider.itemsOf(workout),
      at,
      (i) => _provider.doneIn(workout, i.exercise),
    );
    // Without a program nobody but the person knows that it is over.
    if (next == null && workout.day != null) return _finish(last: set);
    final l = AppLocalizations.of(context);
    setState(() {
      _go(next?.at);
      if (record) {
        _record = (set: set, was: _provider.bestOf(set.exercise, before: set)!);
        // He cannot believe it, and then he can.
        _pet
          ..be(Habitually.idle)
          ..act(PetAct.surprise).then((_) {
            if (mounted && _record?.set == set) _pet.act(PetAct.cheer);
          });
        Future.delayed(const Duration(milliseconds: 2900), () {
          if (mounted && _record?.set == set) _afterRecord();
        });
      }
    });
    if (next?.rest ?? false) {
      _provider.setRest(item.rest);
      if (!record) _sit();
      unawaited(NotificationService.instance.requestPermissions());
    }
    _tell();
    showMessage(
      context,
      l.listed([nameOf(l, set.exercise), wordsOf(l, set)]),
      onUndo: () async {
        _provider.setRest(0);
        await _provider.removeSet(set.id);
        if (!mounted) return;
        setState(() {
          _record = null;
          _go(at);
          _weight = set.weight;
          _setReps(set.reps);
        });
      },
    );
  }

  void _afterRecord() {
    setState(() => _record = null);
    if (_provider.rest != null) _sit();
  }

  /// Ends the workout. [last] is the set that ended it, which Undo takes back.
  Future<void> _finish({WorkoutSet? last}) async {
    final workout = _provider.active;
    if (workout == null) return;
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final provider = _provider;
    await provider.finish(workout);
    _hide();
    if (!mounted) return;
    if (provider.setsOf(workout.id).isEmpty) return navigator.pop();
    showMessage(
      context,
      l.workoutDone(workout.day),
      onUndo: () async {
        if (provider.active != null) return;
        if (last != null) await provider.removeSet(last.id);
        await provider.reopen(workout);
        navigator
          ..popUntil((route) => route.isFirst)
          ..push(
            MaterialPageRoute<void>(
              builder: (_) => LiveScreen(exercise: last?.exercise),
            ),
          );
      },
    );
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => DoneScreen(workout.id, fresh: true),
      ),
    );
  }

  Future<void> _add() async {
    final key = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const LibraryScreen(pick: true),
      ),
    );
    final workout = _provider.active;
    if (key == null || workout == null || !mounted) return;
    final l = AppLocalizations.of(context);
    final items = _provider.itemsOf(workout);
    final there = items.indexWhere((i) => i.exercise == key);
    if (there >= 0) {
      showMessage(context, l.alreadyInDay);
      return setState(() => _go(there));
    }
    await _provider.setItems(workout, [...items, PlanItem.of(key)]);
    if (!mounted) return;
    setState(() => _go(items.length));
    showMessage(
      context,
      l.listed([l.addedIt, nameOf(l, key)]),
      onUndo: () async {
        final now = _provider.active;
        if (now == null || _provider.doneIn(now, key) > 0) return;
        final left = [
          for (final i in now.items)
            if (i.exercise != key) i,
        ];
        await _provider.setItems(now, left);
        if (mounted) setState(() => _go(_nextAfterLast(now, left)));
      },
    );
  }

  Future<void> _list() async {
    final l = AppLocalizations.of(context);
    final workout = _provider.active!;
    final choice = await showSheet<Object>(
      context,
      _ListSheet(_at),
      title: l.listed([
        l.workoutName(workout.day),
        l.minutes(_provider.minutesOf(workout)),
      ]),
    );
    if (!mounted) return;
    switch (choice) {
      case final int at:
        _provider.setRest(0);
        setState(() => _go(at));
      case _Ask.add:
        await _add();
      case _Ask.pause:
        _provider.pause();
      case _Ask.finish:
        await _finish();
    }
  }

  /// One that was opened by mistake leaves nothing behind.
  void _leave() {
    final workout = _provider.active;
    if (workout != null &&
        _provider.setsOf(workout.id).isEmpty &&
        (workout.day != null || workout.items.isEmpty)) {
      _provider.delete(workout.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final workout = provider.active;
    if (workout == null) return ColoredBox(color: World.move.field);
    final items = provider.itemsOf(workout);
    final phase = provider.paused
        ? _Phase.paused
        : _record != null
        ? _Phase.record
        : _at == null || _at! >= items.length
        ? _Phase.next
        : provider.rest != null
        ? _Phase.rest
        : _Phase.set;
    final world = switch (phase) {
      _Phase.set || _Phase.next => World.move,
      _Phase.rest || _Phase.paused => World.wine,
      _Phase.record => World.done,
    };
    final (body, foot) = switch (phase) {
      _Phase.set => _set(l, workout, items),
      _Phase.rest => _rest(l, workout, items),
      _Phase.record => _newRecord(l),
      _Phase.paused => _pause(l, workout),
      _Phase.next => _next(l, workout),
    };
    final rest = provider.rest;
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _leave();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: world.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: ColoredBox(
          color: world.field,
          child: Stack(
            children: [
              if (phase == _Phase.rest && rest != null)
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.bottomCenter,
                    heightFactor:
                        (provider.restLeft.inMilliseconds /
                                rest.total.inMilliseconds)
                            .clamp(0.0, 1.0),
                    child: ColoredBox(color: world.light),
                  ),
                ),
              Scaffold(
                backgroundColor: Colors.transparent,
                bottomNavigationBar: foot.isEmpty
                    ? null
                    : Foot(world, foot, paint: false),
                body: InWorld(
                  world,
                  paint: false,
                  child: SafeArea(
                    bottom: false,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(key: ValueKey(phase), child: body),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _head(AppLocalizations l, String title) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      children: [
        TopIcon(
          'close',
          MaterialLocalizations.of(context).closeButtonTooltip,
          () => Navigator.maybePop(context),
        ),
        const SizedBox(width: 4),
        TopTitle(title),
        TopIcon('list', l.exercises, _list),
      ],
    ),
  );

  // ── A set ──

  (Widget, List<Widget>) _set(
    AppLocalizations l,
    Workout workout,
    List<PlanItem> items,
  ) {
    final item = items[_at!];
    final load = exerciseOf(item.exercise).load;
    final body = Column(
      children: [
        _head(l, nameOf(l, item.exercise)),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: SizedBox(
                height: max(box.maxHeight, load.hasWeight ? 460 : 400),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _figure(l, item.exercise)),
                            SizedBox(
                              width: 92,
                              child: _tally(l, workout, item),
                            ),
                          ],
                        ),
                      ),
                      _numbers(l, load),
                      _hint(l, workout, item, load),
                      const SizedBox(height: 4),
                      _ruler(l, load),
                      if (load.hasWeight) ...[
                        const SizedBox(height: 6),
                        _repButtons(l),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return (
      body,
      [
        Expanded(
          child: BigButton(l.done, onPressed: () => _done(workout, items)),
        ),
      ],
    );
  }

  Widget _figure(AppLocalizations l, String exercise) => Pressable(
    label: l.seeIt,
    scale: 0.98,
    onTap: () => open(context, ExerciseScreen(exercise, onlyLook: true)),
    child: SizedBox.expand(
      child: switch (lifts[exercise]) {
        final lift? => LiftView(
          _players.putIfAbsent(lift, () => LiftPlayer(lift)),
        ),
        null => LayoutBuilder(
          builder: (context, box) => Center(
            child: FittedBox(
              child: BodyMap(
                musclesOf(exercise),
                height: max(80, box.maxHeight - 12),
              ),
            ),
          ),
        ),
      },
    ),
  );

  Widget _tally(AppLocalizations l, Workout workout, PlanItem item) {
    final world = World.move;
    final sets = [
      for (final s in _provider.setsOf(workout.id))
        if (s.exercise == item.exercise) s,
    ];
    final before = _provider.previousSets(item.exercise, workout);
    final total = max(item.sets, sets.length + 1);
    return Column(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(height: 3),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 50),
              child: _chip(
                radius: BorderRadius.vertical(
                  top: Radius.circular(i == 0 ? 20 : 8),
                  bottom: Radius.circular(i == total - 1 ? 20 : 8),
                ),
                onTap: i < sets.length
                    ? () => showSets(context, workout.id, item.exercise)
                    : null,
                color: i < sets.length
                    ? _provider.isRecord(sets[i])
                          ? World.done.field
                          : world.light
                    : i == sets.length
                    ? world.ink
                    : world.deep,
                ink: i == sets.length ? world.field : world.ink,
                text: i < sets.length
                    ? wordsOf(l, sets[i])
                    : i == sets.length
                    ? l.setNo(i + 1)
                    : before.isEmpty
                    ? setWords(l, item.exercise, 0, item.reps)
                    : wordsOf(l, before[min(i, before.length - 1)]),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _chip({
    required BorderRadius radius,
    required Color color,
    required Color ink,
    required String text,
    VoidCallback? onTap,
  }) => Material(
    color: color,
    borderRadius: radius,
    child: InkWell(
      borderRadius: radius,
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _big(String value, String unit, String label, {VoidCallback? onTap}) =>
      Pressable(
        label: '$label, $value $unit',
        onTap: onTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.bottomStart,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontSize: 122,
                  height: 0.82,
                  letterSpacing: -6,
                  fontWeight: FontWeight.w800,
                  fontFeatures: tabularFigures,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                unit,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontSize: 30,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );

  Future<void> _typeReps(AppLocalizations l, {required bool held}) async {
    final reps = await askNumber(
      context,
      title: held ? l.seconds : l.reps,
      unit: '',
      initial: _reps,
      whole: true,
      max: held ? 3600 : 999,
    );
    if (reps != null && mounted) setState(() => _setReps(reps.round()));
  }

  Widget _numbers(AppLocalizations l, Load load) => SizedBox(
    height: 96,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: load.hasWeight
          ? [
              Expanded(
                child: _big(
                  kilos(_weight),
                  l.kg,
                  l.weight,
                  onTap: () async {
                    final weight = await askNumber(
                      context,
                      title: l.weight,
                      unit: l.kg,
                      initial: massShown(_weight),
                      allowZero: load.min == 0,
                      max: usUnits ? 2200 : 1000,
                    );
                    if (weight != null && mounted) {
                      setState(() => _weight = massStored(weight));
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Pressable(
                label: l.repCount(_reps),
                onTap: () => _typeReps(l, held: false),
                child: Text(
                  '× $_reps',
                  textDirection: TextDirection.ltr,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 64,
                    height: 0.95,
                    letterSpacing: -2.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ),
            ]
          : [
              Expanded(
                child: load == Load.time
                    ? _big(
                        clock(_holding == null ? _reps : _held),
                        '',
                        l.seconds,
                        onTap: () => _typeReps(l, held: true),
                      )
                    : _big(
                        '$_reps',
                        l.repsWord(_reps),
                        l.reps,
                        onTap: () => _typeReps(l, held: false),
                      ),
              ),
            ],
    ),
  );

  Widget _hint(AppLocalizations l, Workout workout, PlanItem item, Load load) {
    final before = _provider.previousSets(item.exercise, workout);
    final done = _provider.doneIn(workout, item.exercise);
    final then = before.isEmpty ? null : before[min(done, before.length - 1)];
    final plates = platesFor(_weight, _bar);
    final locked = context.watch<PlusService>().locked;
    final to = locked || then == null ? null : nextLift(item, before);
    final text =
        to != null &&
            to == (weight: _weight, reps: _reps) &&
            (then!.weight != _weight || then.reps != _reps)
        ? l.tryThis(wordsOf(l, then))
        : _provider.wouldBeat(item.exercise, _weight, _reps)
        ? l.aNewBest
        : then == null
        ? _provider.bestOf(item.exercise) == null
              ? l.firstTime
              : ''
        : then.weight == _weight && then.reps == _reps
        ? l.sameAsLast
        : l.lastTime(wordsOf(l, then));
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.2),
              style: const TextStyle(fontSize: 19, height: 1.15),
            ),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.5,
            ),
            child: switch (load) {
              Load.bar => _side(
                locked
                    ? l.whatToLoad
                    : plates.isEmpty
                    ? l.justTheBar
                    : '\u2066${plates.map(kilos).join(' + ')}\u2069 ${l.aSide}',
                () async {
                  if (needsPlus(context)) return;
                  final chosen = await showPlates(context, _weight, _bar);
                  if (chosen == null || !mounted) return;
                  setState(() {
                    _weight = chosen.$1;
                    _bar = chosen.$2;
                  });
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setDouble(_barKey, _bar);
                },
              ),
              Load.bells => Text(
                l.inEachHand,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Load.self => _side(
                _weight > 0 ? '+ ${kilos(_weight)} ${l.kg}' : l.addWeight,
                () async {
                  final weight = await askNumber(
                    context,
                    title: l.addWeight,
                    unit: l.kg,
                    initial: massShown(_weight),
                    allowZero: true,
                    max: usUnits ? 660 : 300,
                  );
                  if (weight != null && mounted) {
                    setState(() => _weight = massStored(weight));
                  }
                },
              ),
              Load.time => _side(
                _holding == null ? l.timeIt : l.stop,
                () => setState(() {
                  if (_holding == null) {
                    _holding = DateTime.now();
                  } else {
                    _reps = max(1, _held);
                    _holding = null;
                  }
                }),
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }

  Widget _side(String text, VoidCallback onTap) => Pressable(
    radius: 16,
    onTap: onTap,
    child: Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: World.move.light,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        widthFactor: 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    ),
  );

  Widget _ruler(AppLocalizations l, Load load) {
    final value = (load.hasWeight ? massShown(_weight) : _reps.toDouble())
        .clamp(load.min, load.max);
    void set(double to) => setState(() {
      if (load.hasWeight) {
        _weight = massStored(to);
      } else {
        _reps = to.round();
      }
    });
    String say(double v) => switch (load) {
      Load.time => l.secondCount(v.round()),
      Load.self => l.repCount(v.round()),
      _ => '${formatNumber(v, decimals: 2)} ${l.kg}',
    };
    Widget step(String icon, String label, double by) => Pressable(
      label: label,
      radius: 24,
      onTap: () {
        HapticFeedback.selectionClick();
        set(stepped(value, by).clamp(load.min, load.max));
      },
      child: SizedBox(
        width: 52,
        height: 84,
        child: Center(child: AppIcon(icon, size: 24, color: World.move.field)),
      ),
    );
    return Container(
      height: 88,
      decoration: BoxDecoration(
        color: World.move.ink,
        borderRadius: BorderRadius.circular(26),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          step('minus', l.fewer, -load.step),
          Expanded(
            child: Ruler(
              key: ValueKey(load),
              min: load.min,
              max: load.max,
              step: load.step,
              every: load.every,
              value: value.toDouble(),
              label: load.hasWeight
                  ? l.weight
                  : load == Load.time
                  ? l.seconds
                  : l.reps,
              say: say,
              onChanged: set,
              inverted: true,
            ),
          ),
          step('plus', l.moreOf, load.step),
        ],
      ),
    );
  }

  Widget _repButtons(AppLocalizations l) => SizedBox(
    height: 58,
    child: Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Pressable(
              label: l.repCount(_from + i),
              selected: _reps == _from + i,
              radius: 8,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _reps = _from + i);
              },
              child: Container(
                decoration: BoxDecoration(
                  color: _reps == _from + i ? World.move.ink : World.move.deep,
                  borderRadius: BorderRadiusDirectional.horizontal(
                    start: Radius.circular(i == 0 ? 22 : 8),
                    end: Radius.circular(i == 6 ? 22 : 8),
                  ),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${_from + i}',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: _reps == _from + i
                          ? World.move.field
                          : World.move.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  // ── Between sets ──

  /// Him with the words above, in what is left of the screen.
  Widget _scene({required Widget top, Widget? below}) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    // These words are large already, and must fit without scrolling.
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          top,
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                _pet
                  ..x = box.maxWidth / 2
                  ..y = box.maxHeight - 20
                  ..scale = min(1, (box.maxHeight - 20) / 310);
                return box.maxHeight < 90
                    ? const SizedBox.shrink()
                    : PetView(_pet);
              },
            ),
          ),
          ?below,
        ],
      ),
    ),
  );

  Widget _headline(String text, double size) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      text,
      textScaler: TextScaler.noScaling,
      style: askStyle(
        AppLocalizations.of(context),
        size,
      ).copyWith(fontFeatures: tabularFigures),
    ),
  );

  (Widget, List<Widget>) _rest(
    AppLocalizations l,
    Workout workout,
    List<PlanItem> items,
  ) {
    final item = items[_at!];
    final left = _provider.restLeft;
    final no = _provider.doneIn(workout, item.exercise) + 1;
    final offer = _provider.offer(workout, item, next: _suggests);
    final body = Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 44),
          child: _scene(
            top: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label:
                      '${l.rest}, ${clock((left.inMilliseconds / 1000).ceil())}',
                  excludeSemantics: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      clock((left.inMilliseconds / 1000).ceil()),
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 144,
                        height: 0.9,
                        letterSpacing: -7,
                        fontWeight: FontWeight.w800,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(l.breathe, style: const TextStyle(fontSize: 22)),
              ],
            ),
            below: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: World.move.field,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: InWorld(
                    World.move,
                    paint: false,
                    child: ExercisePicture(item.exercise, size: 76),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        no == 1 ? nameOf(l, item.exercise) : l.thenSet(no),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        setWords(l, item.exercise, offer.weight, offer.reps),
                        style: const TextStyle(fontSize: 21, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _head(l, ''),
      ],
    );
    Widget by(String text, String label, int seconds) => SizedBox(
      width: 84,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        button: true,
        onTap: () => _provider.addRest(seconds),
        child: BigButton(
          text,
          quiet: true,
          color: World.wine.deeper,
          onPressed: () => _provider.addRest(seconds),
        ),
      ),
    );
    return (
      body,
      [
        by('\u221215', l.less15, -15),
        Expanded(
          child: BigButton(l.goNow, onPressed: () => _provider.setRest(0)),
        ),
        by('+15', l.more15, 15),
      ],
    );
  }

  (Widget, List<Widget>) _newRecord(AppLocalizations l) {
    final record = _record!;
    return (
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _afterRecord,
        child: Semantics(
          liveRegion: true,
          child: _scene(
            top: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 44),
                _headline(l.newRecord, 62),
                const SizedBox(height: 6),
                Text(
                  l.listed([
                    wordsOf(l, record.set),
                    l.wasBefore(wordsOf(l, record.was)),
                  ]),
                  style: const TextStyle(fontSize: 24, height: 1.3),
                ),
              ],
            ),
          ),
        ),
      ),
      const [],
    );
  }

  (Widget, List<Widget>) _pause(AppLocalizations l, Workout workout) => (
    _scene(
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 44),
          _headline(l.paused, 76),
          const SizedBox(height: 8),
          Text(
            l.pausedNote(l.minutes(_provider.minutesOf(workout))),
            style: const TextStyle(fontSize: 22, height: 1.3),
          ),
        ],
      ),
    ),
    [
      Expanded(
        child: BigButton(
          l.finish,
          quiet: true,
          color: World.wine.deeper,
          onPressed: _finish,
        ),
      ),
      Expanded(
        flex: 2,
        child: BigButton(l.carryOn, onPressed: _provider.resume),
      ),
    ],
  );

  (Widget, List<Widget>) _next(AppLocalizations l, Workout workout) {
    final started = _provider.setsOf(workout.id).isNotEmpty;
    return (
      Column(
        children: [
          _head(l, ''),
          Expanded(
            child: _scene(
              top: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _headline(started ? l.whatNext : l.pickFirst, 62),
                  const SizedBox(height: 8),
                  Text(
                    started ? l.whatNextNote : l.pickFirstNote,
                    style: const TextStyle(fontSize: 21, height: 1.3),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      [
        if (started) BigButton(l.finish, quiet: true, onPressed: _finish),
        Expanded(child: BigButton(l.addExercise, onPressed: _add)),
      ],
    );
  }
}

enum _Ask { add, pause, finish }

/// Everything in the workout, to go to another exercise or to end.
class _ListSheet extends StatelessWidget {
  final int? at;

  const _ListSheet(this.at);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final workout = provider.active;
    if (workout == null) return const SizedBox.shrink();
    final items = provider.itemsOf(workout);
    final now = at != null && at! < items.length ? items[at!] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel.rows(
          children: [
            for (final (i, item) in items.indexed)
              Semantics(
                selected: i == at,
                child: ColoredBox(
                  color: i == at ? World.night.deeper : Colors.transparent,
                  child: ExerciseRow(
                    item.exercise,
                    note: l.doneOf(
                      provider.doneIn(workout, item.exercise),
                      item.sets,
                    ),
                    trailing:
                        provider.doneIn(workout, item.exercise) < item.sets
                        ? null
                        : AppIcon('check', size: 26, color: World.done.field),
                    onTap: () => Navigator.pop(context, i),
                  ),
                ),
              ),
            ItemRow(
              title: l.addExercise,
              trailing: const AppIcon('plus', size: 24),
              onTap: () => Navigator.pop(context, _Ask.add),
            ),
          ],
        ),
        if (now != null) ...[
          const SizedBox(height: 10),
          Panel.rows(
            children: [
              CountRow(
                label: l.restAfterSet,
                value: now.rest.toDouble(),
                text: clock(now.rest),
                min: 0,
                max: 600,
                step: 15,
                onChanged: (v) => provider.setItems(workout, [
                  for (final (i, item) in items.indexed)
                    i == at ? item.copyWith(rest: v.round()) : item,
                ]),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: BigButton(
                l.pauseWorkout,
                quiet: true,
                color: World.night.deeper,
                onPressed: () => Navigator.pop(context, _Ask.pause),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: BigButton(
                l.finish,
                onPressed: () => Navigator.pop(context, _Ask.finish),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
