import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/database_service.dart';
import '../../utils/calculations.dart';
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

enum Calc {
  water(World.water, ['weight', 'heat']),
  calories(World.food, [
    'weight',
    'height',
    'age',
    'gender',
    'activity',
    'aim',
  ]),
  lift(World.move, ['load', 'reps']),
  fat(World.calm, ['gender', 'waist', 'neck', 'height', 'hips']),
  range(World.done, ['height']),
  bmi(World.wine, ['weight', 'height']);

  const Calc(this.world, this.inputs);

  final World world;
  final List<String> inputs;

  String get source => switch (this) {
    water || lift => '',
    calories => 'https://pubmed.ncbi.nlm.nih.gov/2305711/',
    fat => 'https://www.ncbi.nlm.nih.gov/books/NBK235939/',
    range || bmi =>
      'https://www.who.int/news-room/fact-sheets/detail/obesity-and-overweight',
  };
}

/// Six questions. Turn the marks and the answer moves with them.
class CalculatorsScreen extends StatelessWidget {
  const CalculatorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: InWorld(
          World.night,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Row(
                    children: [
                      TopIcon(
                        'back',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      TopTitle(l.calculators),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => ListView(
                      padding: EdgeInsets.zero,
                      physics: const ClampingScrollPhysics(),
                      children: [
                        for (final calc in Calc.values)
                          _slab(
                            context,
                            l,
                            calc,
                            max(84, (box.maxHeight - inset) / 6) +
                                (calc == Calc.values.last ? inset : 0),
                          ),
                      ],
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

  Widget _slab(
    BuildContext context,
    AppLocalizations l,
    Calc calc,
    double height,
  ) => InWorld(
    calc.world,
    child: Pressable(
      scale: 0.98,
      radius: 0,
      onTap: () => open(context, CalcScreen(calc)),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l.calcQuestion(calc.name),
                    style: askStyle(l, 40),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const AppIcon('chevron', size: 28),
            ],
          ),
        ),
      ),
    ),
  );
}

typedef _Answer = ({
  String big,
  String unit,
  String say,
  Widget? picture,

  /// Makes it the goal and gives back what it was. Null when it is not one.
  Future<VoidCallback> Function()? use,
  bool used,
});

class CalcScreen extends StatefulWidget {
  final Calc calc;

  const CalcScreen(this.calc, {super.key});

  @override
  State<CalcScreen> createState() => _CalcScreenState();
}

class _CalcScreenState extends State<CalcScreen> {
  late final _lifter = Pet(
    x: 195,
    y: 198,
    scale: 0.72,
    instead: 'plates',
    insteadSize: 1.1,
  )..be(Habitually.lift);

  late String _on = widget.calc.inputs.first;

  /// What the answer is made of. A choice is the place of its option.
  final _v = <String, double>{
    'weight': 70, 'height': 170, 'age': 30, 'gender': 0, 'heat': 1, //
    'activity': 1, 'aim': 1, 'load': 60, 'reps': 6, 'waist': 84, 'neck': 38,
    'hips': 98,
  };

  /// Smallest, largest, step, and how many steps lie between two labels.
  static const _ranges = {
    'weight': (30.0, 200.0, 0.5, 10),
    'height': (120.0, 220.0, 1.0, 10),
    'age': (14.0, 90.0, 1.0, 10),
    'load': (20.0, 260.0, 2.5, 4),
    'reps': (1.0, 12.0, 1.0, 1),
    'waist': (50.0, 160.0, 0.5, 20),
    'neck': (25.0, 60.0, 0.5, 10),
    'hips': (60.0, 170.0, 0.5, 20),
  };

  /// The ruler of [id], as it is shown.
  static (double, double, double, int) _rulerOf(String id) =>
      (usUnits
          ? const {
              'weight': (66.0, 440.0, 1.0, 10),
              'height': (48.0, 86.0, 1.0, 12),
              'load': (45.0, 570.0, 5.0, 4),
              'waist': (20.0, 63.0, 0.5, 10),
              'neck': (10.0, 24.0, 0.25, 4),
              'hips': (24.0, 67.0, 0.5, 10),
            }[id]
          : null) ??
      _ranges[id]!;

  static double _toShown(String id, double v) => switch (id) {
    'weight' || 'load' => massShown(v),
    'height' || 'waist' || 'neck' || 'hips' => lengthShown(v),
    _ => v,
  };

  static double _toStored(String id, double v) => switch (id) {
    'weight' || 'load' => massStored(v),
    'height' || 'waist' || 'neck' || 'hips' => lengthStored(v),
    _ => v,
  };

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  @override
  void dispose() {
    _lifter.dispose();
    super.dispose();
  }

  /// Starts from what is known already.
  Future<void> _prefill() async {
    final fitness = context.read<FitnessProvider>();
    final you = await DatabaseService().fetchUserProfile();
    if (!mounted) return;
    final known = {
      'weight': fitness.latestWeight?.weight ?? you.weightKg,
      'height': you.heightCm,
      'age': you.age?.toDouble(),
      'gender': switch (you.gender) {
        null => null,
        Gender.male => 0.0,
        Gender.female => 1.0,
      },
      'waist': [
        for (final (_, b) in fitness.bodies)
          if (b.waist > 0) b.waist,
      ].lastOrNull,
    };
    setState(() {
      for (final MapEntry(:key, :value) in known.entries) {
        if (value == null) continue;
        final range = _ranges[key];
        _v[key] = range == null
            ? value
            : value.clamp(range.$1, range.$2).toDouble();
      }
    });
  }

  double _d(String key) => _v[key]!;
  int _i(String key) => _v[key]!.round();
  bool get _man => _i('gender') == 0;

  List<String> get _inputs => [
    for (final id in widget.calc.inputs)
      if (id != 'hips' || !_man) id,
  ];

  List<String>? _options(AppLocalizations l, String id) => switch (id) {
    'gender' => l.genderLabels,
    'heat' => l.heatLabels,
    'activity' => l.activityLabels,
    'aim' => l.aimLabels,
    _ => null,
  };

  String _shown(AppLocalizations l, String id) {
    if (_options(l, id) case final options?) return options[_i(id)];
    return switch (id) {
      'weight' || 'load' => '${weightOf(_d(id))} ${l.kg}',
      'height' => l.height(_d(id)),
      'waist' || 'neck' || 'hips' => '${lengthOf(_d(id))} ${l.cm}',
      _ => formatNumber(_d(id), decimals: 1),
    };
  }

  // ── Answers ──

  _Answer _answer(AppLocalizations l) {
    switch (widget.calc) {
      case Calc.water:
        final ml = waterNeed(_d('weight'), _i('heat'));
        final goal = (ml / 50).round() * 50;
        final water = context.watch<WaterProvider>();
        return (
          big: formatNumber(ml),
          unit: l.ml,
          say: l.glassesADay((ml / 250).round()),
          picture: _Glasses(ml / 250),
          used: water.dailyGoalMl == goal,
          use: () async {
            final was = water.dailyGoalMl;
            await water.setGoal(goal);
            return () => water.setGoal(was);
          },
        );
      case Calc.calories:
        final need = foodNeed(
          kg: _d('weight'),
          cm: _d('height'),
          age: _d('age'),
          man: _man,
          activity: _i('activity'),
          aim: _i('aim'),
        );
        final fitness = context.watch<FitnessProvider>();
        final goal = <String, double>{
          'calories': (need.kcal / 10).round() * 10,
          'protein': need.protein.toDouble(),
          'carbs': need.carbs.toDouble(),
          'fat': need.fat.toDouble(),
        };
        Future<void> set(Map<String, double> to) => fitness.updateMacroTargets(
          calories: to['calories']!,
          protein: to['protein']!,
          carbs: to['carbs']!,
          fat: to['fat']!,
        );
        return (
          big: formatNumber(need.kcal),
          unit: l.kcal,
          say: need.least ? l.caloriesFloor : l.caloriesSay,
          picture: _Parts([
            ('${need.protein} ${l.gram}', l.protein, need.protein * 4),
            ('${need.carbs} ${l.gram}', l.carbs, need.carbs * 4),
            ('${need.fat} ${l.gram}', l.fats, need.fat * 9),
          ]),
          used: goal.entries.every(
            (e) => fitness.macroTargets[e.key] == e.value,
          ),
          use: () async {
            final was = Map.of(fitness.macroTargets);
            await set(goal);
            return () => set(was);
          },
        );
      case Calc.lift:
        final best = bestLift(_d('load'), _i('reps'));
        final by = Load.bar.step;
        double step(double kg) => (massShown(kg) / by).round() * by;
        _lifter.load(
          platesFor(massStored(step(best)).clamp(bars.first, 300), bars.first),
        );
        return (
          big: formatNumber((massShown(best) * 2).round() / 2, decimals: 1),
          unit: l.kg,
          say: l.liftSay,
          picture: Column(
            children: [
              SizedBox(
                height: 204,
                child: LayoutBuilder(
                  builder: (context, box) =>
                      PetView(_lifter..x = box.maxWidth / 2),
                ),
              ),
              const SizedBox(height: 8),
              _Parts([
                for (final reps in const [3, 5, 8, 10])
                  (
                    formatNumber(step(best / (1 + reps / 30)), decimals: 1),
                    '\u2066× $reps\u2069',
                    1,
                  ),
              ]),
            ],
          ),
          used: false,
          use: null,
        );
      case Calc.fat:
        final fat = bodyFat(
          man: _man,
          waist: _d('waist'),
          neck: _d('neck'),
          hips: _d('hips'),
          cm: _d('height'),
        );
        if (fat == null) {
          return (
            big: '–',
            unit: '',
            say: l.fatCheck,
            picture: null,
            used: false,
            use: null,
          );
        }
        final from = max(2, (fat - 4).round()), to = (fat + 4).round();
        return (
          big: '${fat.round()}',
          unit: '%',
          say: l.fatSay(from, to),
          picture: _Scale(
            0,
            60,
            (from.toDouble(), to.toDouble()),
            const [10, 20, 30, 40, 50],
          ),
          used: false,
          use: null,
        );
      case Calc.range:
        final (from, to) = healthyRange(_d('height'));
        int shown(int kg) => massShown(kg.toDouble()).round();
        return (
          big: '${shown(from)}–${shown(to)}',
          unit: l.kg,
          say: l.rangeSay,
          picture: _Scale(
            usUnits ? 44 : 20,
            usUnits ? 286 : 130,
            (shown(from).toDouble(), shown(to).toDouble()),
            usUnits
                ? const [90, 130, 170, 210, 250]
                : const [40, 60, 80, 100, 120],
          ),
          used: false,
          use: null,
        );
      case Calc.bmi:
        final x = bmi(_d('weight'), _d('height'));
        return (
          big: formatNumber(x, decimals: 1),
          unit: '',
          say: l.bmiSay,
          picture: _Scale(
            14,
            40,
            (18.5, 24.9),
            const [18.5, 25, 30, 35],
            pin: x,
            word: l.usual,
          ),
          used: false,
          use: null,
        );
    }
  }

  Future<void> _use(Future<VoidCallback> Function() use) async {
    final l = AppLocalizations.of(context);
    HapticFeedback.mediumImpact();
    final undo = await use();
    if (mounted) showMessage(context, l.newGoalSet, onUndo: undo);
  }

  void _how(AppLocalizations l) {
    final calc = widget.calc;
    showSheet<void>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final text in [l.calcHow(calc.name), l.notADoctor])
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text(
                text,
                style: const TextStyle(fontSize: 19, height: 1.4),
              ),
            ),
          if (calc.source.isNotEmpty)
            BigButton(
              l.readTheSource,
              quiet: true,
              onPressed: () => launchUrl(Uri.parse(calc.source)),
            ),
        ],
      ),
      title: l.howItWorks,
    );
  }

  // ── Looks ──

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = widget.calc.world;
    final answer = _answer(l);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        bottomNavigationBar: InWorld(
          world,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(14, 8, 14, 16),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _values(l, world),
                  const SizedBox(height: 10),
                  _control(l, world),
                ],
              ),
            ),
          ),
        ),
        body: InWorld(
          world,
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
                      TopTitle(l.calcQuestion(widget.calc.name)),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
                    children: [
                      Semantics(
                        liveRegion: true,
                        label: '${answer.big} ${answer.unit}',
                        excludeSemantics: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                answer.big,
                                textDirection: TextDirection.ltr,
                                textScaler: TextScaler.noScaling,
                                style: const TextStyle(
                                  fontSize: 112,
                                  height: 0.95,
                                  letterSpacing: -5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                answer.unit,
                                textScaler: TextScaler.noScaling,
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        answer.say,
                        style: const TextStyle(fontSize: 20, height: 1.3),
                      ),
                      const SizedBox(height: 18),
                      if (answer.picture case final picture?)
                        ExcludeSemantics(
                          excluding: widget.calc != Calc.calories,
                          child: picture,
                        ),
                      if (answer.use case final use?) ...[
                        const SizedBox(height: 16),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: BigButton(
                            answer.used ? l.thisIsYourGoal : l.makeItMyGoal,
                            small: true,
                            quiet: answer.used,
                            onPressed: answer.used ? null : () => _use(use),
                          ),
                        ),
                      ],
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Pressable(
                          onTap: () => _how(l),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            child: Text(
                              l.howItWorks,
                              style: TextStyle(
                                fontSize: 18,
                                decoration: TextDecoration.underline,
                                decorationColor: world.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// What the answer is made of. The chosen one is turned below.
  Widget _values(AppLocalizations l, World world) {
    final all = _inputs;
    final cut = switch (all.length) {
      4 => 2,
      > 4 => 3,
      final n => n,
    };
    Widget tab(String id) {
      final on = id == _on;
      final name = l.calcInput(id), shown = _shown(l, id);
      final ink = on ? world.field : world.ink;
      return Expanded(
        child: Pressable(
          label: '$name, $shown',
          selected: on,
          radius: 8,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _on = id);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: on ? world.ink : world.deep,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  style: TextStyle(fontSize: 17, height: 1.25, color: ink),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    shown,
                    style: TextStyle(
                      fontSize: 25,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Column(
        children: [
          for (final (i, row) in [
            all.take(cut),
            if (all.length > cut) all.skip(cut),
          ].indexed) ...[
            if (i > 0) const SizedBox(height: 3),
            Row(
              children: [
                for (final (j, id) in row.indexed) ...[
                  if (j > 0) const SizedBox(width: 3),
                  tab(id),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _control(AppLocalizations l, World world) {
    final id = _on;
    if (_options(l, id) case final options?) {
      return SizedBox(
        height: 88,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, option) in options.indexed) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  // Longer words get more room.
                  flex: 6 + option.length,
                  child: Pressable(
                    label: option,
                    selected: _i(id) == i,
                    radius: 8,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _v[id] = i.toDouble());
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: _i(id) == i ? world.ink : world.light,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _i(id) == i ? world.field : world.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    final (from, to, step, every) = _rulerOf(id);
    return Ruler(
      key: ValueKey(id),
      min: from,
      max: to,
      step: step,
      every: every,
      value: _toShown(id, _d(id)),
      label: l.calcInput(id),
      say: (_) => _shown(l, id),
      onChanged: (v) => setState(() => _v[id] = _toStored(id, v)),
    );
  }
}

/// As many glasses as it is, the last one only as full as it has to be.
class _Glasses extends StatelessWidget {
  final double count;

  const _Glasses(this.count);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final each = box.maxWidth / (count > 10 ? 6 : 5);
      return Wrap(
        children: [
          for (var i = 0; i < count; i++)
            SizedBox(
              width: each,
              height: each * 1.05,
              child: FittedBox(
                child: ObjectArt(
                  'glass',
                  size: 120,
                  level: 0.84 * (count - i).clamp(0, 1),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// One bar cut into what it is made of.
class _Parts extends StatelessWidget {
  /// Each with its amount, its name and its share.
  final List<(String, String, num)> parts;

  const _Parts(this.parts);

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    final all = parts.fold<num>(0, (sum, p) => sum + p.$3);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Row(
        children: [
          for (final (i, (amount, name, share)) in parts.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              // A small share still has to show its words.
              flex: (100 * max(share / all, 0.24)).round(),
              child: Container(
                constraints: const BoxConstraints(minHeight: 76),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: i == 0
                      ? world.ink
                      : i.isOdd
                      ? world.light
                      : world.deep,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: i == 0 ? world.field : world.ink),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (text, size) in [(amount, 23.0), (name, 17.0)])
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            text,
                            style: TextStyle(
                              fontSize: size,
                              height: 1.25,
                              fontWeight: size > 20
                                  ? FontWeight.w800
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A span on a line of numbers, and a needle where you are. No part of it is
/// good or bad.
class _Scale extends StatelessWidget {
  final double from, to;
  final (double, double) span;
  final List<double> marks;
  final double? pin;
  final String word;

  const _Scale(
    this.from,
    this.to,
    this.span,
    this.marks, {
    this.pin,
    this.word = '',
  });

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        double at(double v) =>
            ((v - from) / (to - from)).clamp(0.0, 1.0) * box.maxWidth;
        return SizedBox(
          height: 126,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 12,
                left: 0,
                right: 0,
                height: 80,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: world.deep,
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 12,
                height: 80,
                start: at(span.$1),
                width: max(8, at(span.$2) - at(span.$1)),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: world.ink,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      word,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: world.field,
                      ),
                    ),
                  ),
                ),
              ),
              if (pin case final pin?)
                PositionedDirectional(
                  top: 0,
                  height: 100,
                  start: at(pin) - 8,
                  width: 16,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: world.pet,
                      border: Border.all(color: world.field, width: 4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              for (final mark in marks)
                PositionedDirectional(
                  top: 100,
                  start: at(mark) - 30,
                  width: 60,
                  child: Text(
                    formatNumber(mark, decimals: 1),
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
