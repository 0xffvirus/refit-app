import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../main.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/pet_service.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../habit_tracker/habit_scene.dart';
import '../recipes/recipe_bits.dart';
import '../settings/pet_screen.dart';
import '../workout/workout_bits.dart';

/// Six short steps and no account. It ends with a real glass of water.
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

typedef _Goal = ({
  double min,
  double max,
  double step,
  int every,
  double value,
  String art,
});

/// The ones that can begin with a number.
const _goals = <String, _Goal>{
  'water': (
    min: 1000, max: 5000, step: 100, every: 5, value: 2000, art: 'big', //
  ),
  'food': (
    min: 1400, max: 4500, step: 50, every: 10, value: 2200, art: 'kabsa', //
  ),
  'habits': (
    min: 5, max: 90, step: 5, every: 2, value: 15, art: 'bookOpen', //
  ),
  'gym': (min: 1, max: 7, step: 1, every: 1, value: 3, art: 'dumbbell'),
};

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const _steps = 6;

  final _pet = Pet(x: 195, y: 300, instead: null);
  late final _drunk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  final _name = TextEditingController();

  int _step = 0;

  /// In the order they were chosen: the first one gets a goal.
  final _care = <String>[];
  double _value = 2000;

  /// What to begin with, once it was said.
  (String, double)? _goal;
  bool _noName = false, _first = false, _busy = false;

  String get _subject =>
      _care.firstWhere(_goals.containsKey, orElse: () => 'water');

  @override
  void initState() {
    super.initState();
    _enter(0);
  }

  @override
  void dispose() {
    _drunk.dispose();
    _name.dispose();
    _pet.dispose();
    super.dispose();
  }

  // ── Steps ──

  /// What he does on [step].
  void _enter(int step) {
    _pet
      ..x = 195
      ..y = 300
      ..flip = false
      ..scale = 1;
    switch (step) {
      case 0:
        _pet
          ..be(Habitually.idle)
          ..act(PetAct.wave);
      case 2:
        _value = _goals[_subject]!.value;
        _pet.be(Habitually.hold, item: _goals[_subject]!.art, size: 0.95);
      case 5:
        _pet
          ..x = 262
          ..flip = true
          ..be(Habitually.idle);
      default:
        _pet.be(Habitually.idle);
    }
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    _enter(step);
    setState(() => _step = step);
  }

  Future<void> _speak(String code) async {
    _go(1);
    await context.read<LocaleProvider>().setLocale(Locale(code));
  }

  Future<void> _named() async {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _noName = true);
    unawaited(context.read<PetService>().setName(name));
    _go(4);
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

  /// Keeps what was chosen and opens the app. Also for who skips the rest.
  Future<void> _finish() async {
    if (_busy) return;
    _busy = true;
    try {
      await _begin();
    } catch (e) {
      // None of it is worth keeping someone out of the app.
      debugPrint('First goal not kept: $e');
    }
    final db = DatabaseService();
    final profile = await db.fetchUserProfile();
    await db.updateUserProfile(profile.copyWith(onboardingSeen: true));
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
    Habit habit(String name, String icon, int color) => Habit(
      id: const Uuid().v4(),
      name: name,
      icon: icon,
      color: color,
      sortOrder: 0,
      createdAt: DateTime.now(),
    );
    if (_care.contains('fasting')) {
      await FastingService.instance.change(
        () => FastingService.instance.ramadan = true,
      );
    }
    switch (_goal) {
      case ('water', final ml):
        await water.setGoal(ml.round());
      case ('food', final kcal):
        // A quarter protein, a little less than half carbs, the rest fat.
        await fitness.updateMacroTargets(
          calories: kcal,
          protein: (kcal * 0.25 / 4).roundToDouble(),
          carbs: (kcal * 0.45 / 4).roundToDouble(),
          fat: (kcal * 0.30 / 9).roundToDouble(),
        );
      case ('habits', final minutes):
        await habits.saveHabit(
          habit(
            l.presetName('book'),
            'book',
            3,
          ).copyWith(target: minutes.round(), unit: 'min'),
        );
      case ('gym', final days):
        await habits.saveHabit(
          habit(
            l.presetName('gym'),
            'gym',
            5,
          ).copyWith(weeklyTarget: days.round()),
        );
    }
  }

  // ── Looks ──

  World get _world => switch (_step) {
    0 => World.calm,
    2 => _cares.firstWhere((c) => c.$1 == _subject).$2,
    3 => World.move,
    5 => _first ? World.done : World.water,
    _ => World.night,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = _world;
    final off = context.watch<PetService>().mode == PetMode.off;
    final (title, note) = switch (_step) {
      0 => (l.hello, l.aboutAMinute),
      1 => (l.whatMatters, ''),
      2 => l.firstGoal(_subject),
      3 => (l.andMyName, ''),
      4 => (l.howMuchOf(petName(context)), ''),
      _ when _first => (l.yourFirst, off ? l.yourFirstAlone : l.yourFirstNote),
      _ => (off ? l.waterAlone : l.waterTogether, ''),
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_first && !_busy) _go(_step - 1);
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
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _words(l, title, note),
                              ..._body(l, world),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    // The ground goes on under the button.
                    color: _step == 1 || _step == 4 ? world.field : world.deep,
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

  Widget _top(AppLocalizations l) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
    child: SizedBox(
      height: 48,
      child: Row(
        children: [
          if (_step > 0 && !_first)
            TopIcon(
              'back',
              MaterialLocalizations.of(context).backButtonTooltip,
              () {
                if (!_busy) _go(_step - 1);
              },
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              label: l.stepOf(_step + 1, _steps),
              child: PageMarks(_step, _steps),
            ),
          ),
          const SizedBox(width: 8),
          if (_step > 0 && _step < 5)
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

  Widget _words(AppLocalizations l, String title, String note) =>
      TweenAnimationBuilder<double>(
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
                  style: askStyle(
                    l,
                    MediaQuery.sizeOf(context).width < 360 ? 42 : 52,
                  ),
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

  List<Widget> _body(AppLocalizations l, World world) => switch (_step) {
    1 => [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: _CareGrid(
          _care,
          onTap: (id) => setState(
            () => _care.contains(id) ? _care.remove(id) : _care.add(id),
          ),
        ),
      ),
    ],
    2 => [
      Expanded(child: _Stage(_pet)),
      ColoredBox(
        color: world.deep,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InWorld(world, paint: false, child: _wheel(l)),
        ),
      ),
    ],
    3 => [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _nameField(l, world),
      ),
      Expanded(child: _Stage(_pet)),
    ],
    4 => [
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: PetModes(
          value: context.watch<PetService>().mode,
          onChanged: context.read<PetService>().setMode,
        ),
      ),
    ],
    5 => [Expanded(child: _Stage(_pet, glass: _drunk))],
    _ => [Expanded(child: _Stage(_pet))],
  };

  Widget _wheel(AppLocalizations l) {
    final goal = _goals[_subject]!;
    return Wheel(
      min: goal.min,
      max: goal.max,
      step: goal.step,
      every: goal.every,
      value: _value,
      unit: switch (_subject) {
        'food' => l.kcal,
        'habits' => l.minutesWord(20),
        'gym' => l.daysUnit,
        _ => l.ml,
      },
      label: l.firstGoal(_subject).$1,
      onChanged: (v) {
        _pet
          ..kick(Joint.sq, v > _value ? -1.4 : 1.4)
          ..kick(Joint.eF, v > _value ? 4 : -3);
        _value = v;
      },
    );
  }

  Widget _nameField(AppLocalizations l, World world) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _name,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [
          LengthLimitingTextInputFormatter(PetService.longestName),
        ],
        cursorColor: world.ink,
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: world.ink,
        ),
        decoration: InputDecoration(
          hintText: l.name,
          hintStyle: TextStyle(color: world.deeper),
          fillColor: world.light,
          errorText: _noName ? l.requiredField : null,
          errorStyle: TextStyle(color: world.ink, fontSize: 17),
        ),
        onChanged: (_) {
          _pet.kick(Joint.eF, 3);
          setState(() => _noName = false);
        },
        onSubmitted: (_) => _named(),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          for (final (i, (en, ar)) in petNames.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Choice(
                label: l.isArabic ? ar : en,
                selected: _name.text == (l.isArabic ? ar : en),
                onTap: () {
                  _pet.act(PetAct.nod);
                  setState(() {
                    _name.text = l.isArabic ? ar : en;
                    _noName = false;
                  });
                },
              ),
            ),
          ],
        ],
      ),
    ],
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
    return switch (_step) {
      0 => Row(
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
      1 => lime(
        _care.isEmpty ? l.pickOne : l.next,
        _care.isEmpty ? null : () => _go(2),
      ),
      2 => BigButton(
        l.thatsMyGoal,
        onPressed: () {
          _goal = (_subject, _value);
          if (_name.text.isEmpty) {
            _name.text = context.read<PetService>().nameIn(arabic: l.isArabic);
          }
          _go(3);
        },
      ),
      3 => BigButton(l.thatsIt, onPressed: _named),
      4 => lime(l.good, () => _go(5)),
      _ when _first => BigButton(l.openMyDay, onPressed: _finish),
      _ => BigButton(l.yes(l.mlAmount(200)), onPressed: _busy ? null : _drink),
    };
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
    final off = context.watch<PetService>().mode == PetMode.off;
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
                      start: off ? 128 : 18,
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
