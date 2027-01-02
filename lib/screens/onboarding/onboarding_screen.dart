import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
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
import '../../services/parts.dart';
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/part_tiles.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../habit_tracker/habit_scene.dart';
import '../plus/ai_consent.dart';
import '../plus/plus_screen.dart';
import '../progress/plan_screen.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'first_looks.dart';
import 'first_plan.dart';

/// What somebody wants the app for, who they are as far as that needs it, the
/// day that comes out of it, and what Plus is. No account, and every question
/// can be left out.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { hello, name, parts, health, you, height, weight, moves, plan }

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _longestName = 30;

  final _pet = Pet(x: 195, y: 300, instead: null);
  final _name = TextEditingController();

  _Step _step = _Step.hello;

  final _parts = <AppPart>{};
  final _you = About();

  /// Goals that were changed by hand.
  final _mine = <AppPart, double>{};

  /// Where the wheels are, in the units that are shown.
  double _age = 25, _height = 0, _weight = 0;
  bool _busy = false;

  /// What Apple Health answered is not asked again.
  bool _knowsGender = false, _knowsAge = false, _knowsHeight = false;

  /// The last weight in Apple Health. Only where the wheel starts, because
  /// people weigh something else by now.
  double? _lastKg;

  /// Only what changes something for this person.
  List<_Step> get _steps => [
    for (final step in _Step.values)
      if (switch (step) {
        _Step.health => HealthService().isSupported,
        _Step.you => !_knowsGender || !_knowsAge,
        // Only food is worked out from it.
        _Step.height => _has(AppPart.food) && !_knowsHeight,
        _Step.weight =>
          _has(AppPart.water) || _has(AppPart.food) || _has(AppPart.body),
        _Step.moves => _has(AppPart.water) || _has(AppPart.food),
        _Step.plan => _planned.isNotEmpty,
        _ => true,
      })
        step,
  ];

  bool get _asksAim => _has(AppPart.food) && !_you.young;

  bool _has(AppPart part) => _parts.contains(part);

  /// The parts that have something to begin with.
  List<AppPart> get _planned => [
    for (final part in _parts)
      if (switch (part) {
        AppPart.food => !_you.young,
        // Going to bed early is a habit.
        AppPart.sleep => _has(AppPart.habits),
        AppPart.body || AppPart.coach => false,
        _ => true,
      })
        part,
  ]..sort((a, b) => a.index - b.index);

  double _goal(AppPart part) =>
      _mine[part] ?? _you.suggested(part.name) ?? goals[part.name]!.easy;

  @override
  void initState() {
    super.initState();
    _enter(_step);
  }

  @override
  void dispose() {
    _name.dispose();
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
      case _Step.name:
        _pet.be(Habitually.listen);
      case _Step.you:
        _age = (_you.age ?? 25).toDouble();
        _pet.be(Habitually.hold, item: 'letter');
      case _Step.height:
        _height = lengthShown(_you.cm ?? 170).roundToDouble();
        _pet.be(Habitually.hold, item: 'tape');
      case _Step.weight:
        _weight = massShown(_you.kg ?? _lastKg ?? 70).roundToDouble();
        _pet.be(Habitually.hold, item: 'scales');
      case _Step.moves:
        _pet.be(Habitually.run);
      case _Step.health || _Step.parts || _Step.plan:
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

  void _next() {
    final steps = _steps, next = steps.indexOf(_step) + 1;
    next < steps.length ? _go(steps[next]) : _finish();
  }

  void _back() => _go(_steps[_steps.indexOf(_step) - 1]);

  Future<void> _speak(String code) async {
    _next();
    await context.read<LocaleProvider>().setLocale(Locale(code));
  }

  /// Keeps what the wheels of this step say, or that there is no answer.
  void _turned({required bool said}) {
    switch (_step) {
      case _Step.you:
        if (!said) _you.gender = null;
        _you.age = said ? _age.round() : null;
      case _Step.height:
        _you.cm = said ? lengthStored(_height) : null;
      default:
        _you.kg = said ? massStored(_weight) : null;
    }
    _next();
  }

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
        _knowsGender = about.gender != null;
        _knowsAge = about.age != null;
        _knowsHeight = about.cm != null;
      }
    } catch (e) {
      debugPrint('Apple Health not read: $e');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _next();
  }

  Future<void> _setUnits(bool us) async {
    final cm = lengthStored(_height), kg = massStored(_weight);
    await context.read<LocaleProvider>().setUsUnits(us);
    if (!mounted) return;
    setState(() {
      _height = lengthShown(cm).roundToDouble();
      _weight = massShown(kg).roundToDouble();
    });
  }

  Future<void> _change(AppPart part) async {
    final l = AppLocalizations.of(context);
    final goal = goals[part.name]!;
    final (title, _) = l.firstGoal(part.name);
    final value = await askWheel(
      context,
      title: title,
      unit: _unit(l, part),
      min: goal.min,
      max: goal.max,
      step: goal.step,
      every: goal.every,
      value: _goal(part),
      // Somebody who wants less than the least is told why there is one.
      note: part == AppPart.food && (_you.food?.least ?? false)
          ? l.caloriesFloor
          : null,
      world: lookOf(part).$1,
    );
    if (value != null && mounted) setState(() => _mine[part] = value);
  }

  /// Keeps what was said, shows Plus once and opens the app. Also for who
  /// skips the rest.
  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = AppLocalizations.of(context);
    try {
      // Who picked nothing sees everything.
      if (_parts.isNotEmpty) await context.read<Parts>().only(_parts);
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
            day: _planned.contains(AppPart.food) ? _big(l, AppPart.food) : '',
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
    for (final part in _planned) {
      if (!seen &&
          _you.suggested(part.name) == null &&
          part != AppPart.fasting) {
        continue;
      }
      switch (part) {
        case AppPart.water:
          await water.setGoal(_goal(part).round());
        case AppPart.food:
          final kcal = _goal(part), need = _you.food;
          final own = need == null || _mine.containsKey(part);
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
        case AppPart.habits:
          await habits.saveHabit(
            habit('book', 3).copyWith(target: _goal(part).round(), unit: 'min'),
          );
        case AppPart.sleep:
          await habits.saveHabit(habit('sleep', 4));
        case AppPart.fasting:
          await FastingService.instance.change(
            () => FastingService.instance.ramadan = true,
          );
        // Today asks for a week of training.
        case AppPart.workout || AppPart.body || AppPart.coach:
      }
    }
  }

  // ── Looks ──

  String _unit(AppLocalizations l, AppPart part) => switch (part) {
    AppPart.food => l.kcal,
    AppPart.habits => l.minutesWord(_goal(part).round()),
    _ => l.ml,
  };

  String _big(AppLocalizations l, AppPart part) => switch (part) {
    AppPart.sleep => l.presetName('sleep'),
    AppPart.fasting => l.ramadan,
    AppPart.workout => l.weekComesNext,
    _ => '${formatNumber(_goal(part))} ${_unit(l, part)}',
  };

  World get _world => switch (_step) {
    _Step.hello || _Step.height || _Step.weight => World.calm,
    _Step.name || _Step.health => World.done,
    _Step.you => World.water,
    _Step.moves => World.move,
    _Step.parts || _Step.plan => World.night,
  };

  (String, String) _words(AppLocalizations l) => switch (_step) {
    _Step.hello => (l.hello, l.aboutAMinute),
    _Step.name => (l.whatsYourName, ''),
    _Step.parts => (l.pickParts, l.pickPartsNote),
    _Step.health => (l.bringItIn, l.bringItInNote),
    _Step.you => (l.aboutYou, l.fitsYou),
    _Step.height => (l.howTall, ''),
    _Step.weight => (l.howHeavy, l.howHeavyNote),
    _Step.moves => (l.howMuchMoving, ''),
    _Step.plan => (
      l.yourPlan(_name.text.trim()),
      _planned.any(_numbered)
          ? l.yourPlanNote(
              workedOut: _planned.any((p) => _you.suggested(p.name) != null),
            )
          : '',
    ),
  };

  bool _numbered(AppPart part) => goals.containsKey(part.name);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = _world;
    final (title, note) = _words(l);
    // Where the ground of the scene goes on under the button.
    final ground = _step != _Step.parts && _step != _Step.plan;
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
            if (at > 0 && _step != _Step.plan)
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
    Widget answers(List<String> labels, int? chosen, ValueChanged<int?> say) =>
        Row(
          spacing: 6,
          children: [
            for (final (i, label) in labels.indexed)
              Expanded(
                child: Answer(
                  label,
                  selected: chosen == i,
                  // The same one again takes it back.
                  onTap: () => setState(() => say(chosen == i ? null : i)),
                ),
              ),
          ],
        );
    final stage = Expanded(child: _Stage(_pet));
    final units = padded(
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
    );
    return switch (_step) {
      _Step.hello || _Step.health => [stage],
      _Step.name => [padded(_nameField(l, world)), stage],
      _Step.parts => [
        padded(
          PartTiles(
            shown: _has,
            onTap: (part) => setState(
              () => _has(part) ? _parts.remove(part) : _parts.add(part),
            ),
          ),
        ),
      ],
      _Step.you => [
        padded(
          answers(
            l.genderLabels,
            _you.gender?.index,
            (i) => _you.gender = i == null ? null : Gender.values[i],
          ),
        ),
        // Without him the age is seen on a small phone as well.
        if (MediaQuery.sizeOf(context).height > 700) stage else const Spacer(),
        _wheel(l.howOld, world, 10, 100, l.yearUnit, _age, (age) => _age = age),
      ],
      _Step.height => [
        units,
        stage,
        _wheel(
          l.howTall,
          world,
          usUnits ? 39 : 100,
          usUnits ? 90 : 230,
          l.cm,
          _height,
          (height) => _height = height,
          every: usUnits ? 12 : 10,
          say: usUnits ? (inches) => l.height(lengthStored(inches)) : null,
        ),
      ],
      _Step.weight => [
        if (!_steps.contains(_Step.height)) units,
        stage,
        _wheel(
          l.howHeavy,
          world,
          usUnits ? 44 : 20,
          usUnits ? 660 : 300,
          l.kg,
          _weight,
          (weight) => _weight = weight,
          step: usUnits ? 1 : 0.5,
        ),
      ],
      _Step.moves => [
        padded(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              for (final from in const [0, 2])
                answers(
                  l.activityLabels.sublist(from, from + 2),
                  switch (_you.moves) {
                    final at? when at >= from && at < from + 2 => at - from,
                    _ => null,
                  },
                  (i) => _you.moves = i == null ? null : from + i,
                ),
              if (_asksAim) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    l.whatWeight,
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                answers(l.aimLabels, _you.aim, (i) => _you.aim = i),
              ],
            ],
          ),
        ),
        stage,
      ],
      _Step.plan => [
        padded(
          PlanBands([
            for (final part in _planned)
              (
                world: lookOf(part).$1,
                art: lookOf(part).$2,
                name: part == AppPart.habits
                    ? l.presetName('book')
                    : l.partName(part),
                big: _big(l, part),
                onTap: _numbered(part) ? () => _change(part) : null,
              ),
          ]),
        ),
      ],
    };
  }

  Widget _wheel(
    String label,
    World world,
    double min,
    double max,
    String unit,
    double value,
    ValueChanged<double> onChanged, {
    double step = 1,
    int every = 10,
    String Function(double)? say,
  }) => ColoredBox(
    color: world.deep,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wheel(
        // It starts again in other units.
        key: ValueKey((label, usUnits)),
        min: min,
        max: max,
        step: step,
        every: every,
        value: value,
        unit: unit,
        label: label,
        say: say,
        onChanged: (v) {
          _pet
            ..kick(Joint.sq, v > value ? -1.4 : 1.4)
            ..kick(Joint.eF, v > value ? 4 : -3);
          onChanged(v);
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
      _Step.parts => lime(
        _parts.isEmpty ? l.pickOne : l.next,
        _parts.isEmpty ? null : _next,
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
      _Step.you || _Step.height || _Step.weight => turned(),
      _Step.moves => switch (_you.moves == null && _you.aim == null) {
        true => BigButton(
          l.ratherNot,
          quiet: true,
          color: world.field,
          onPressed: _next,
        ),
        false => BigButton(l.next, onPressed: _next),
      },
      _Step.plan => lime(
        _busy ? l.oneMoment : l.thatsMyDay,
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

  const _Stage(this.pet);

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
            child: SizedBox(width: 390, height: 335, child: PetView(pet)),
          ),
        ),
      ],
    );
  }
}
