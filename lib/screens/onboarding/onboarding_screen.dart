import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../art/drawing.dart';
import '../../figure/figure.dart';
import '../../figure/lifts.dart';
import '../../l10n/app_localizations.dart';
import '../../main.dart';
import '../../models/habit.dart';
import '../../models/user_profile.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/health_service.dart';
import '../../services/plus_service.dart';
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../habit_tracker/habit_scene.dart';
import '../plus/ai_consent.dart';
import '../plus/plus_screen.dart';
import '../progress/plan_screen.dart';
import '../recipes/recipe_bits.dart';
import '../workout/exercise_screen.dart';
import '../workout/workout_bits.dart';
import 'first_looks.dart';
import 'first_plan.dart';

/// Who somebody is, the day that comes out of it, a real glass of water, what
/// he can do, and what Plus is. No account, and every question can be left
/// out.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

/// What someone can care about, its colour and its object.
const _cares = [
  ('water', World.water, 'big'),
  ('food', World.food, 'kabsa'),
  ('habits', World.done, 'book'),
  ('gym', World.move, 'dumbbell'),
  ('sleep', World.calm, 'bed'),
  ('fasting', World.wine, 'dates'),
];

enum _Step {
  hello,
  name,
  cares,
  health,
  gender,
  age,
  height,
  weight,
  moves,
  aim,
  plan,
  water,
  tell,
  lift,
  more,
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const _longestName = 30;

  final _pet = Pet(x: 195, y: 300, instead: null);
  late final _drunk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  final _name = TextEditingController();
  final _lift = LiftPlayer(lifts['squat']!);

  _Step _step = _Step.hello;

  /// In the order they were chosen.
  final _care = <String>[];
  final _you = About();

  /// Goals that were changed by hand.
  final _mine = <String, double>{};

  /// Where the wheel of this step is, in the units that are shown.
  double _value = 0;
  bool _first = false, _busy = false;

  /// What Apple Health answered, so it is not asked again.
  final _known = <_Step>{};

  /// The last weight in Apple Health. Only where the wheel starts, because
  /// people weigh something else by now.
  double? _lastKg;

  /// Only what changes something for this person.
  List<_Step> get _steps => [
    for (final step in _Step.values)
      if (switch (step) {
        _Step.health => HealthService().isSupported,
        _Step.gender || _Step.age || _Step.height => !_known.contains(step),
        _Step.moves => _has('water') || _has('food'),
        _Step.aim => _has('food') && !_you.young,
        _Step.tell => PlusService.instance.hasAi,
        _Step.lift => _has('gym'),
        _ => true,
      })
        step,
  ];

  bool _has(String care) => _care.contains(care);
  double _goal(String care) =>
      _mine[care] ?? _you.suggested(care) ?? goals[care]!.easy;

  @override
  void initState() {
    super.initState();
    _enter(_step);
  }

  @override
  void dispose() {
    _drunk.dispose();
    _name.dispose();
    _lift.dispose();
    _pet.dispose();
    super.dispose();
  }

  // ── Steps ──

  /// What he does on [step].
  void _enter(_Step step) {
    _pet
      ..x = 195
      ..y = 300
      ..flip = false
      ..scale = 1;
    switch (step) {
      case _Step.hello:
        _pet
          ..be(Habitually.idle)
          ..act(PetAct.wave);
      case _Step.name || _Step.gender:
        _pet.be(Habitually.listen);
      case _Step.age:
        _value = (_you.age ?? 25).toDouble();
        _pet.be(Habitually.hold, item: 'letter');
      case _Step.height:
        _value = lengthShown(_you.cm ?? 170).roundToDouble();
        _pet.be(Habitually.hold, item: 'tape');
      case _Step.weight:
        _value = massShown(_you.kg ?? _lastKg ?? 70).roundToDouble();
        _pet.be(Habitually.hold, item: 'scales');
      case _Step.moves:
        _pet.be(Habitually.run);
      case _Step.aim:
        _pet.be(Habitually.hold, item: 'kabsa', size: 0.95);
      case _Step.water:
        _pet
          ..x = 262
          ..flip = true
          ..be(Habitually.idle);
      case _Step.health || _Step.tell:
        _pet.be(Habitually.idle);
      case _Step.cares || _Step.plan || _Step.lift || _Step.more:
        _pet.be(Habitually.idle);
    }
  }

  void _go(_Step step) {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    _enter(step);
    if (step != _Step.hello) {
      Sounds.play(step == _Step.plan ? Sound.done : Sound.tap);
    }
    setState(() => _step = step);
  }

  void _next() => _go(_steps[_steps.indexOf(_step) + 1]);
  void _back() => _go(_steps[_steps.indexOf(_step) - 1]);

  Future<void> _speak(String code) async {
    _next();
    await context.read<LocaleProvider>().setLocale(Locale(code));
  }

  /// Keeps the answer of this step, or that there is none.
  void _say(VoidCallback answer) {
    answer();
    _next();
  }

  void _turned({required bool said}) => _say(() {
    final value = said ? _value : null;
    switch (_step) {
      case _Step.age:
        _you.age = value?.round();
      case _Step.height:
        _you.cm = value == null ? null : lengthStored(value);
      default:
        _you.kg = value == null ? null : massStored(value);
    }
  });

  /// Takes what Apple Health knows. The past itself comes in once the app is
  /// open, because it can take a minute.
  Future<void> _connect() async {
    if (_busy) return;
    setState(() => _busy = true);
    final health = HealthService();
    try {
      if (await health.requestPermissions()) {
        await health.setEnabled(true);
        final about = await health.about();
        _you
          ..gender = about.gender ?? _you.gender
          ..age = about.age ?? _you.age
          ..cm = about.cm ?? _you.cm;
        _lastKg = about.kg;
        _known.addAll([
          if (about.gender != null) _Step.gender,
          if (about.age != null) _Step.age,
          if (about.cm != null) _Step.height,
        ]);
      }
    } catch (e) {
      debugPrint('Apple Health not read: $e');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _next();
  }

  Future<void> _setUnits(bool us) async {
    final cm = lengthStored(_value);
    await context.read<LocaleProvider>().setUsUnits(us);
    if (mounted) setState(() => _value = lengthShown(cm).roundToDouble());
  }

  Future<void> _change(String care) async {
    final l = AppLocalizations.of(context);
    final goal = goals[care]!;
    final (title, _) = l.firstGoal(care);
    final value = await askWheel(
      context,
      title: title,
      unit: _unit(l, care),
      min: goal.min,
      max: goal.max,
      step: goal.step,
      every: goal.every,
      value: _goal(care),
      // Somebody who wants less than the least is told why there is one.
      note: care == 'food' && (_you.food?.least ?? false)
          ? l.caloriesFloor
          : null,
      world: _cares.firstWhere((c) => c.$1 == care).$2,
    );
    if (value != null && mounted) setState(() => _mine[care] = value);
  }

  Future<void> _drink() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    final calm = MediaQuery.disableAnimationsOf(context);
    unawaited(_pet.act(PetAct.drink));
    try {
      await context.read<WaterProvider>().addWater(200);
      if (!mounted) return;
      if (!calm) {
        await _drunk.forward();
        await Future<void>.delayed(const Duration(milliseconds: 400));
      } else {
        _drunk.value = 1;
      }
      if (!mounted) return;
      setState(() => _first = true);
      unawaited(_pet.act(PetAct.cheer));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Keeps what was said, shows Plus once and opens the app. Also for who
  /// skips the rest.
  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = AppLocalizations.of(context);
    try {
      await _begin();
    } catch (e) {
      // None of it is worth keeping someone out of the app.
      debugPrint('First goals not kept: $e');
    }
    final db = DatabaseService();
    final name = _name.text.trim();
    final profile = await db.fetchUserProfile();
    await db.updateUserProfile(
      profile.copyWith(
        name: name.isEmpty ? null : name,
        gender: _you.gender,
        age: _you.age,
        heightCm: _you.cm,
        weightKg: _you.kg,
        // Before Plus, so that closing the app there doesn't ask it all again.
        onboardingSeen: true,
      ),
    );
    if (await plusIsForSale() && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => PlusScreen(
            first: true,
            name: name,
            day: _care.contains('food') && !_you.young ? _big(l, 'food') : '',
          ),
        ),
      );
    }
    if (!mounted) return;
    unawaited(
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => const MainShell()),
      ),
    );
  }

  Future<void> _begin() async {
    final l = AppLocalizations.of(context);
    final water = context.read<WaterProvider>();
    final fitness = context.read<FitnessProvider>();
    final habits = context.read<HabitProvider>();
    Habit habit(String icon, int color) => Habit(
      id: const Uuid().v4(),
      name: l.presetName(icon),
      icon: icon,
      color: color,
      sortOrder: 0,
      createdAt: DateTime.now(),
    );
    if (_you.kg case final kg?) {
      await fitness.logWeight(addDays(DateTime.now(), 0), kg);
    }
    if (_you.aim case final aim?) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(planAimKey, aim);
    }
    // Who skips before seeing the plan gets what was worked out, and nothing
    // that was made up.
    final seen = _step.index >= _Step.plan.index;
    for (final care in _care) {
      if (!seen && _you.suggested(care) == null && care != 'fasting') continue;
      switch (care) {
        case 'water':
          await water.setGoal(_goal(care).round());
        case 'food':
          if (_you.young) break;
          final kcal = _goal(care), need = _you.food;
          final own = need == null || _mine.containsKey(care);
          // A quarter protein, a little less than half carbs, the rest fat.
          await fitness.updateMacroTargets(
            calories: kcal,
            protein: own
                ? (kcal * 0.25 / 4).roundToDouble()
                : need.protein.toDouble(),
            carbs: own
                ? (kcal * 0.45 / 4).roundToDouble()
                : need.carbs.toDouble(),
            fat: own ? (kcal * 0.30 / 9).roundToDouble() : need.fat.toDouble(),
          );
        case 'habits':
          await habits.saveHabit(
            habit('book', 3).copyWith(target: _goal(care).round(), unit: 'min'),
          );
        case 'gym':
          await habits.saveHabit(
            habit('gym', 5).copyWith(weeklyTarget: _goal(care).round()),
          );
        case 'sleep':
          await habits.saveHabit(habit('sleep', 4));
        case 'fasting':
          await FastingService.instance.change(
            () => FastingService.instance.ramadan = true,
          );
      }
    }
  }

  // ── Looks ──

  String _unit(AppLocalizations l, String care) => switch (care) {
    'food' => l.kcal,
    'habits' => l.minutesWord(_goal(care).round()),
    'gym' => l.daysUnit,
    _ => l.ml,
  };

  String _big(AppLocalizations l, String care) => switch (care) {
    'gym' => l.nTimesAWeek(_goal(care).round()),
    _ => '${formatNumber(_goal(care))} ${_unit(l, care)}',
  };

  World get _world => switch (_step) {
    _Step.hello || _Step.age => World.calm,
    _Step.name || _Step.health => World.done,
    _Step.gender || _Step.moves || _Step.lift => World.move,
    _Step.height => World.water,
    _Step.weight => World.calm,
    _Step.aim => World.food,
    _Step.water => _first ? World.done : World.water,
    _ => World.night,
  };

  (String, String) _words(AppLocalizations l) => switch (_step) {
    _Step.hello => (l.hello, l.aboutAMinute),
    _Step.name => (l.whatsYourName, ''),
    _Step.cares => (l.whatMatters, ''),
    _Step.health => (l.bringItIn, l.bringItInNote),
    _Step.gender => (l.manOrWoman, l.fitsYou),
    _Step.age => (l.howOld, ''),
    _Step.height => (l.howTall, ''),
    _Step.weight => (l.howHeavy, l.howHeavyNote),
    _Step.moves => (l.howMuchMoving, ''),
    _Step.aim => (l.whatWeight, ''),
    _Step.plan => (
      l.yourPlan(_name.text.trim()),
      _care.any((c) => _numbered(c))
          ? l.yourPlanNote(
              workedOut: _care.any((c) => _you.suggested(c) != null),
            )
          : '',
    ),
    _Step.water =>
      _first ? (l.yourFirst, l.yourFirstNote) : (l.waterTogether, ''),
    _Step.tell => (l.sayItOnce, l.sayItOnceNote),
    _Step.lift => (l.moveMe, l.moveMeNote),
    _Step.more => (l.andMore, ''),
  };

  bool _numbered(String care) =>
      goals.containsKey(care) && (care != 'food' || !_you.young);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = _world;
    final (title, note) = _words(l);
    // Where the ground of the scene goes on under the button.
    final ground = !const {
      _Step.cares,
      _Step.plan,
      _Step.lift,
      _Step.more,
    }.contains(_step);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_Title(title, note), ..._body(l, world)],
    );
    return PopScope(
      canPop: _step == _Step.hello,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_busy) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: world.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: world.field,
          body: InWorld(
            world,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _top(l),
                  Expanded(
                    child: CustomScrollView(
                      key: ValueKey(_step),
                      physics: const ClampingScrollPhysics(),
                      slivers: [
                        ground
                            ? SliverFillRemaining(
                                hasScrollBody: false,
                                child: body,
                              )
                            : SliverToBoxAdapter(child: body),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    color: ground ? world.deep : world.field,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        max(16, MediaQuery.paddingOf(context).bottom),
                      ),
                      child: _foot(l, world),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _top(AppLocalizations l) {
    final steps = _steps, at = steps.indexOf(_step);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            if (at > 0)
              TopIcon(
                'back',
                MaterialLocalizations.of(context).backButtonTooltip,
                () {
                  if (!_busy) _back();
                },
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                label: l.stepOf(at + 1, steps.length),
                child: PageMarks(at, steps.length),
              ),
            ),
            const SizedBox(width: 8),
            if (at > 0 && _step != _Step.more)
              Pressable(
                onTap: _finish,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 11,
                  ),
                  child: Text(
                    l.skip,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.2),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(AppLocalizations l, World world) {
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: child,
    );
    Widget answers(List<String> labels, int? chosen, ValueChanged<int> say) =>
        padded(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              for (final (i, label) in labels.indexed)
                Answer(
                  label,
                  selected: chosen == i,
                  onTap: () => _say(() => say(i)),
                ),
            ],
          ),
        );
    final stage = Expanded(child: _Stage(_pet));
    return switch (_step) {
      _Step.hello || _Step.health => [stage],
      _Step.name => [padded(_nameField(l, world)), stage],
      _Step.cares => [
        padded(
          _CareGrid(
            _care,
            onTap: (id) =>
                setState(() => _has(id) ? _care.remove(id) : _care.add(id)),
          ),
        ),
      ],
      _Step.gender => [
        padded(
          Row(
            spacing: 6,
            children: [
              for (final gender in Gender.values)
                Expanded(
                  child: Answer(
                    l.genderLabels[gender.index],
                    selected: _you.gender == gender,
                    onTap: () => _say(() => _you.gender = gender),
                  ),
                ),
            ],
          ),
        ),
        stage,
      ],
      _Step.age => [stage, _wheel(l, world, 10, 100, l.yearUnit)],
      _Step.height => [
        padded(
          Row(
            spacing: 6,
            children: [
              for (final us in const [false, true])
                Expanded(
                  child: Choice(
                    label: l.unitNames(us),
                    selected: usUnits == us,
                    onTap: () => _setUnits(us),
                  ),
                ),
            ],
          ),
        ),
        stage,
        _wheel(
          l,
          world,
          usUnits ? 39 : 100,
          usUnits ? 90 : 230,
          l.cm,
          every: usUnits ? 12 : 10,
          say: usUnits ? (inches) => l.height(lengthStored(inches)) : null,
        ),
      ],
      _Step.weight => [
        stage,
        _wheel(
          l,
          world,
          usUnits ? 44 : 20,
          usUnits ? 660 : 300,
          l.kg,
          step: usUnits ? 1 : 0.5,
        ),
      ],
      _Step.moves => [
        answers(l.activityLabels, _you.moves, (i) => _you.moves = i),
        stage,
      ],
      _Step.aim => [answers(l.aimLabels, _you.aim, (i) => _you.aim = i), stage],
      _Step.plan => [
        padded(
          PlanBands([
            for (final (id, world, art) in _cares)
              if (_has(id) && (id != 'food' || !_you.young))
                (
                  world: world,
                  art: art,
                  name: switch (id) {
                    'water' => l.water,
                    'food' => l.food,
                    'habits' => l.presetName('book'),
                    'gym' => l.gym,
                    'sleep' => l.sleep,
                    _ => l.fasting,
                  },
                  big: switch (id) {
                    'sleep' => l.presetName('sleep'),
                    'fasting' => l.ramadan,
                    _ => _big(l, id),
                  },
                  onTap: _numbered(id) ? () => _change(id) : null,
                ),
          ]),
        ),
      ],
      _Step.water => [Expanded(child: _Stage(_pet, glass: _drunk))],
      _Step.tell => [Expanded(child: TellSample(_pet, stage: _Stage(_pet)))],
      _Step.lift => [padded(Moving(_lift, 'squat', short: true))],
      _Step.more => [padded(MoreToFind(lifts: !_has('gym')))],
    };
  }

  Widget _wheel(
    AppLocalizations l,
    World world,
    double min,
    double max,
    String unit, {
    double step = 1,
    int every = 10,
    String Function(double)? say,
  }) => ColoredBox(
    color: world.deep,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wheel(
        // It starts again in other units.
        key: ValueKey((_step, usUnits)),
        min: min,
        max: max,
        step: step,
        every: every,
        value: _value,
        unit: unit,
        label: _words(l).$1,
        say: say,
        onChanged: (v) {
          _pet
            ..kick(Joint.sq, v > _value ? -1.4 : 1.4)
            ..kick(Joint.eF, v > _value ? 4 : -3);
          _value = v;
        },
      ),
    ),
  );

  Widget _nameField(AppLocalizations l, World world) => TextField(
    controller: _name,
    textCapitalization: TextCapitalization.words,
    autofillHints: const [AutofillHints.givenName],
    textInputAction: TextInputAction.done,
    inputFormatters: [LengthLimitingTextInputFormatter(_longestName)],
    cursorColor: world.ink,
    style: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w800,
      color: world.ink,
    ),
    decoration: InputDecoration(
      hintText: l.yourName,
      hintStyle: TextStyle(color: world.deeper),
      fillColor: world.light,
    ),
    onChanged: (_) {
      _pet.kick(Joint.eF, 3);
      setState(() {});
    },
    onSubmitted: (_) => _next(),
  );

  Widget _foot(AppLocalizations l, World world) {
    // On dark steps the way on is the colour of the app.
    Widget lime(String label, VoidCallback? onPressed) => InWorld(
      World.done,
      paint: false,
      child: BigButton(
        label,
        quiet: true,
        color: onPressed == null ? World.night.deep : World.done.field,
        ink: onPressed == null ? World.night.ink : World.done.ink,
        onPressed: onPressed,
      ),
    );
    // The answers are buttons themselves, and a tap on one goes on.
    Widget leave(VoidCallback nothing) => BigButton(
      l.ratherNot,
      quiet: true,
      small: true,
      color: world.field,
      onPressed: () => _say(nothing),
    );
    Widget turned() => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        BigButton(l.next, onPressed: () => _turned(said: true)),
        BigButton(
          l.ratherNot,
          quiet: true,
          small: true,
          color: world.field,
          onPressed: () => _turned(said: false),
        ),
      ],
    );
    return switch (_step) {
      _Step.hello => Row(
        children: [
          for (final (code, name) in const [
            ('en', 'English'),
            ('ar', 'العربية'),
          ])
            Expanded(
              child: BigButton(
                name,
                quiet: l.isArabic != (code == 'ar'),
                onPressed: () => _speak(code),
              ),
            ),
        ],
      ),
      _Step.name => BigButton(
        _name.text.trim().isEmpty ? l.ratherNot : l.thatsMe,
        quiet: _name.text.trim().isEmpty,
        color: world.field,
        onPressed: _next,
      ),
      _Step.cares => lime(
        _care.isEmpty ? l.pickOne : l.next,
        _care.isEmpty ? null : _next,
      ),
      _Step.health => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          BigButton(
            _busy ? l.oneMoment : l.connectHealth,
            onPressed: _busy ? null : _connect,
          ),
          BigButton(
            l.startFresh,
            quiet: true,
            small: true,
            color: world.field,
            onPressed: _busy ? null : _next,
          ),
        ],
      ),
      _Step.gender => leave(() => _you.gender = null),
      _Step.age || _Step.height || _Step.weight => turned(),
      _Step.moves => leave(() => _you.moves = null),
      _Step.aim => leave(() => _you.aim = null),
      _Step.plan => lime(l.thatsMyDay, _next),
      _Step.water when !_first => BigButton(
        l.yes(l.mlAmount(200)),
        onPressed: _busy ? null : _drink,
      ),
      _Step.tell => lime(l.next, _next),
      _Step.water || _Step.lift => BigButton(l.next, onPressed: _next),
      _Step.more => lime(
        _busy ? l.oneMoment : l.openMyDay,
        _busy ? null : _finish,
      ),
    };
  }
}

/// What he asks, and a line under it. Comes up a little when it changes.
class _Title extends StatelessWidget {
  final String title, note;

  const _Title(this.title, this.note);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 360;
    return TweenAnimationBuilder<double>(
      key: ValueKey(title),
      tween: Tween(
        begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0,
        end: 1,
      ),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - t)),
          child: child,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.1),
                style: askStyle(l, narrow ? 42 : 52),
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(note, style: const TextStyle(fontSize: 21, height: 1.3)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A hill with him on it, as large as the space allows.
class _Stage extends StatelessWidget {
  final Pet pet;

  /// How much of the glass beside him is drunk. Null without one.
  final Animation<double>? glass;

  const _Stage(this.pet, {this.glass});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const SizedBox(height: 130),
        Positioned.fill(
          child: CustomPaint(
            painter: HabitGround(
              World.of(context),
              56,
              mirror: Directionality.of(context) == TextDirection.rtl,
            ),
          ),
        ),
        Positioned.fill(
          child: FittedBox(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 390,
              height: 335,
              child: Stack(
                children: [
                  if (glass case final glass?)
                    PositionedDirectional(
                      start: 18,
                      top: 300 - 134 * 0.933,
                      child: AnimatedBuilder(
                        animation: glass,
                        builder: (context, _) => ObjectArt(
                          'glass',
                          size: 134,
                          level:
                              0.03 +
                              0.83 *
                                  (1 - Curves.easeInOut.transform(glass.value)),
                        ),
                      ),
                    ),
                  Positioned.fill(child: PetView(pet)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CareGrid extends StatelessWidget {
  final List<String> chosen;
  final ValueChanged<String> onTap;

  const _CareGrid(this.chosen, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String name(String id) => switch (id) {
      'water' => l.water,
      'food' => l.food,
      'habits' => l.habits,
      'gym' => l.gym,
      'sleep' => l.sleep,
      _ => l.fasting,
    };
    Widget tile((String, World, String) care) {
      final (id, world, art) = care;
      final on = chosen.contains(id);
      return Expanded(
        child: InWorld(
          world,
          paint: false,
          child: Pressable(
            label: name(id),
            selected: on,
            radius: 28,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap(id);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 148),
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
              decoration: BoxDecoration(
                color: on ? world.field : World.night.deep,
                borderRadius: BorderRadius.circular(on ? 40 : 20),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: on ? 1.12 : 1,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: ObjectArt(art, size: 76),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      name(id),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: on ? world.ink : World.night.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < _cares.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 4),
          Row(
            children: [
              tile(_cares[i]),
              const SizedBox(width: 4),
              tile(_cares[i + 1]),
            ],
          ),
        ],
      ],
    );
  }
}
