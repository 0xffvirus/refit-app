import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/water_entry.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/water_provider.dart';
import '../../services/tutorial_service.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/tutorial/tutorial_steps.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';

/// The drawing of a container that holds about [ml].
String vesselFor(int ml) => ml <= 250
    ? 'glass'
    : ml <= 450
    ? 'small'
    : 'big';

/// Today's water is a sea that rises to the goal, and he floats on it.
class WaterTrackingScreen extends StatefulWidget {
  const WaterTrackingScreen({super.key});

  @override
  State<WaterTrackingScreen> createState() => _WaterTrackingScreenState();
}

class _WaterTrackingScreenState extends State<WaterTrackingScreen>
    with SingleTickerProviderStateMixin {
  final _bottlesKey = GlobalKey();
  final _goalKey = GlobalKey();

  final _pet = Pet(
    x: 130,
    y: 276,
    scale: 0.74,
    flip: true,
    shadow: false,
    tail: false,
    instead: 'jug',
    insteadSize: 0.66,
  );

  late final Ticker _ticker = createTicker(_tick);
  final _moved = ValueNotifier(0);
  Duration _last = Duration.zero;
  double _time = 0;

  /// The level between 0 and 1, which swings a little when it changes.
  late double _level = _target;
  double _speed = 0;
  double _slosh = 0;

  double get _target {
    final water = context.read<WaterProvider>();
    return (water.totalMl / max(1, water.dailyGoalMl)).clamp(0, 1.04);
  }

  @override
  void initState() {
    super.initState();
    TutorialService.instance.pendingTab.addListener(_onPendingTab);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => TutorialService.instance.onTabEntered(TabId.water),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    TutorialService.instance.pendingTab.removeListener(_onPendingTab);
    _ticker.dispose();
    _moved.dispose();
    _pet.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = min(0.032, (now - _last).inMicroseconds / 1e6);
    _last = now;
    _time += dt;
    _speed += ((_target - _level) * 46 - _speed * 6.4) * dt;
    _level += _speed * dt;
    _slosh *= exp(-dt * 1.7);
    _moved.value++;
  }

  void _onPendingTab() {
    if (TutorialService.instance.pendingTab.value != TabId.water) return;
    TutorialService.instance.clearPending(TabId.water);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showCoachMarks(
        context: context,
        targets: waterTargets(
          context: context,
          bottlesKey: _bottlesKey,
          goalKey: _goalKey,
        ),
        onSeen: () => TutorialService.instance.markSeen(TabId.water),
      );
    });
  }

  Future<void> _drink(int ml) async {
    final l = AppLocalizations.of(context);
    final water = context.read<WaterProvider>();
    final before = water.goalReached;
    final known = {for (final e in water.entries) e.id};
    HapticFeedback.lightImpact();
    final drinking = _pet.act(PetAct.drink, item: vesselFor(ml));
    await water.addWater(ml);
    if (!mounted) return;
    _slosh = 0.9;
    final added = [
      for (final e in water.entries)
        if (!known.contains(e.id)) e.id,
    ];
    showMessage(
      context,
      l.waterLogged(ml),
      onUndo: () {
        for (final id in added) {
          water.removeEntry(id);
        }
      },
    );
    if (!before && water.goalReached) {
      await drinking;
      if (mounted) _pet.act(PetAct.cheer);
    }
  }

  Future<void> _other() async {
    final l = AppLocalizations.of(context);
    final ml = await showSheet<int>(
      context,
      const _AmountSheet(),
      title: l.howMuchWater,
      world: World.water,
    );
    if (ml != null && mounted) await _drink(ml);
  }

  Future<void> _setGoal() async {
    final l = AppLocalizations.of(context);
    final water = context.read<WaterProvider>();
    var goal = water.dailyGoalMl;
    final saved = await showSheet<bool>(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wheel(
              min: 500,
              max: 8000,
              step: 100,
              every: 5,
              value: goal.toDouble(),
              unit: l.ml,
              label: l.dailyGoal,
              onChanged: (value) => goal = value.round(),
            ),
            const SizedBox(height: 16),
            BigButton(l.saveGoal, onPressed: () => Navigator.pop(sheet, true)),
          ],
        ),
      ),
      title: l.yourDailyGoal,
      world: World.water,
    );
    if (saved == true) await water.setGoal(goal);
  }

  void _log() => showSheet<void>(
    context,
    const _LogSheet(),
    title: AppLocalizations.of(context).todaysWater,
    world: World.water,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final left = water.dailyGoalMl - water.totalMl;
    final rtl = l.isArabic;
    final safe = MediaQuery.viewPaddingOf(context);
    if (MediaQuery.disableAnimationsOf(context)) _level = _target;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.water.field,
        body: InWorld(
          World.water,
          child: LayoutBuilder(
            builder: (context, box) {
              final h = box.maxHeight, w = box.maxWidth;
              final floor = h - safe.bottom - 242;
              final empty = floor - 26;
              final full = max(safe.top + 236, empty - 250);
              double yOf(double level) => empty - level * (empty - full);

              return Stack(
                children: [
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: _moved,
                      builder: (context, _) {
                        final y = yOf(_level);
                        final calm = MediaQuery.disableAnimationsOf(context);
                        final bob = calm ? 0.0 : sin(_time * 1.5) * 3;
                        final tilt = calm
                            ? -2.0
                            : sin(_time * 1.1) * 2.6 +
                                  (-_speed * 7).clamp(-9, 9);
                        final x = rtl ? 96.0 : w - 96;
                        return Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _SeaPainter(
                                  far: y - 13,
                                  time: _time,
                                  sun: Offset(
                                    rtl ? 72 : w - 72,
                                    safe.top + 128,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: x - 130,
                              top: y - 11 + bob - 250,
                              width: 260,
                              height: 300,
                              child: Transform.rotate(
                                angle: tilt * pi / 180 * (rtl ? -1 : 1),
                                origin: const Offset(0, 100),
                                child: GestureDetector(
                                  onTap: () => _pet.act(PetAct.poke),
                                  child: Transform.scale(
                                    scale: 0.84,
                                    alignment: const Alignment(0, 0.667),
                                    child: _Boat(pet: _pet),
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _SeaPainter(
                                    near: y,
                                    floor: floor,
                                    time: _time,
                                    slosh: _slosh,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  PositionedDirectional(
                    start: 22,
                    end: 22,
                    top: safe.top + 66,
                    child: IgnorePointer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatNumber(water.totalMl),
                            maxLines: 1,
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                              fontSize: 88,
                              height: 1,
                              letterSpacing: -4,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            left > 0
                                ? l.mlLeft(formatNumber(left))
                                : l.goalReached,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 0,
                    top: full - 24,
                    child: Pressable(
                      key: _goalKey,
                      onTap: _setGoal,
                      child: _GoalLine(
                        text: l.goal,
                        amount: '${formatNumber(water.dailyGoalMl)} ${l.ml}',
                        reached: water.goalReached,
                      ),
                    ),
                  ),
                  if (water.entries.isNotEmpty)
                    PositionedDirectional(
                      start: 22,
                      top: floor - 46,
                      child: Pressable(
                        label: l.todaysWater,
                        onTap: _log,
                        child: _SeaBed(water.entries),
                      ),
                    ),
                  Positioned(
                    left: 10,
                    right: 10,
                    top: floor + 14,
                    child: _vessels(l),
                  ),
                  PositionedDirectional(
                    start: 8,
                    end: 12,
                    top: safe.top + 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).backButtonTooltip,
                          icon: AppIcon(
                            'back',
                            size: 28,
                            color: World.water.ink,
                          ),
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        IconButton(
                          tooltip: l.todaysWater,
                          icon: AppIcon(
                            'list',
                            size: 26,
                            color: World.water.ink,
                          ),
                          onPressed: _log,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _vessels(AppLocalizations l) {
    Widget vessel(
      String art,
      double size,
      String amount,
      String name,
      String label,
      VoidCallback onTap,
    ) => Expanded(
      child: Pressable(
        label: label,
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              height: 112,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ObjectArt(art, size: size),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              amount,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 20,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: Color(0xFFFFFDF6),
              ),
            ),
            Text(
              name,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 17,
                height: 1.25,
                color: Color(0xFFC4E6FF),
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      key: _bottlesKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (ml, size, name) in [
          (200, 84.0, l.glass),
          (330, 98.0, l.smallBottle),
          (600, 110.0, l.bigBottle),
        ])
          vessel(
            vesselFor(ml),
            size,
            l.mlAmount(ml),
            name,
            l.addMl(ml),
            () => _drink(ml),
          ),
        vessel('jug', 92, l.other, l.anyAmount, l.customAmount, _other),
      ],
    );
  }
}

class _GoalLine extends StatelessWidget {
  final String text;
  final String amount;
  final bool reached;

  const _GoalLine({
    required this.text,
    required this.amount,
    required this.reached,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Row(
      children: [
        Container(
          width: 22,
          height: 4,
          color: reached ? World.done.field : World.water.ink,
        ),
        const SizedBox(width: 10),
        Text.rich(
          TextSpan(
            text: '$text ',
            children: [
              TextSpan(
                text: amount,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          style: TextStyle(
            fontSize: 19,
            color: reached ? const Color(0xFFFFFDF6) : null,
          ),
        ),
      ],
    ),
  );
}

/// What was drunk today rests on the bottom of the sea.
class _SeaBed extends StatelessWidget {
  final List<WaterEntry> entries;

  const _SeaBed(this.entries);

  static const _tilts = [-7.0, 5.0, -3.0, 9.0, -5.0, 4.0, -8.0];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 62,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // The latest come first in the list.
        for (final (i, e) in entries.take(7).toList().reversed.indexed)
          Transform.rotate(
            angle: _tilts[i] * pi / 180,
            child: ObjectArt(
              vesselFor(e.amountMl),
              size: e.amountMl <= 250
                  ? 44
                  : e.amountMl <= 450
                  ? 50
                  : 58,
            ),
          ),
      ],
    ),
  );
}

class _Boat extends StatelessWidget {
  final Pet pet;

  const _Boat({required this.pet});

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: PetView(pet)),
      Positioned.fill(
        child: CustomPaint(
          painter: _HullPainter(
            mirror: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    ],
  );
}

class _HullPainter extends CustomPainter {
  final bool mirror;

  _HullPainter({required this.mirror});

  static final _parts = [
    for (final (d, color) in const [
      ('M-92-16H92C88 18 64 30 40 30H-40C-64 30-88 18-92-16Z', 0xFFFF8A4C),
      ('M44-16H92C88 18 64 30 40 30H8C34 22 44 4 44-16Z', 0xFFDE6429),
      ('M-88 0H88L85 11H-85Z', 0xFFFFFDF6),
      ('M44 0H88L85 11H40Z', 0xFFE6D9BF),
      ('M-94-24H94A6 6 0 0 1 94-11H-94A6 6 0 0 1-94-24Z', 0xFF9A5833),
    ])
      (svgPath(d), Color(color)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, 250);
    if (mirror) canvas.scale(-1, 1);
    for (final (path, color) in _parts) {
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_HullPainter old) => old.mirror != mirror;
}

/// Either what is behind the boat, or what is in front of it.
class _SeaPainter extends CustomPainter {
  final double? far;
  final double? near;
  final double? floor;
  final Offset? sun;
  final double time;
  final double slosh;

  _SeaPainter({
    this.far,
    this.near,
    this.floor,
    this.sun,
    required this.time,
    this.slosh = 0,
  });

  static Path _wave(Size size, double y, double high, double long, double at) {
    final path = Path()..moveTo(-long + at, y);
    for (var x = -long + at; x < size.width + long; x += long) {
      path
        ..quadraticBezierTo(x + long / 4, y - high, x + long / 2, y)
        ..quadraticBezierTo(x + long * 3 / 4, y + high, x + long, y);
    }
    return path
      ..lineTo(size.width + long * 2, size.height)
      ..lineTo(-long, size.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const world = World.water;
    if (sun case final at?) {
      canvas.drawCircle(at, 54, Paint()..color = world.light);
    }
    if (far case final y?) {
      canvas.drawPath(
        _wave(size, y, 8, 130, -(time * 12) % 130 - 130),
        Paint()..color = world.deep,
      );
    }
    if (near case final y?) {
      canvas.drawPath(
        _wave(size, y, 8 * (1 + slosh), 104, time * 18 % 104 - 104),
        Paint()..color = world.deeper,
      );
    }
    if (floor case final y?) {
      final w = size.width;
      canvas.drawPath(
        Path()
          ..moveTo(0, y + 10)
          ..cubicTo(w * .2, y - 12, w * .49, y + 20, w * .69, y + 4)
          ..quadraticBezierTo(w * .9, y - 10, w, y + 2)
          ..lineTo(w, size.height)
          ..lineTo(0, size.height)
          ..close(),
        Paint()..color = world.ink,
      );
    }
  }

  @override
  bool shouldRepaint(_SeaPainter old) => true;
}

/// Any amount: the glass fills as the wheel turns.
class _AmountSheet extends StatefulWidget {
  const _AmountSheet();

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  int _ml = 400;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ObjectArt(
            'glass',
            size: 170,
            level: 0.08 + min(1, _ml / 1000) * 0.9,
          ),
        ),
        Wheel(
          min: 50,
          max: 3000,
          step: 10,
          value: _ml.toDouble(),
          unit: l.ml,
          label: l.customAmount,
          onChanged: (ml) => setState(() => _ml = ml.round()),
        ),
        const SizedBox(height: 16),
        BigButton(
          l.logMl(formatNumber(_ml)),
          onPressed: () => Navigator.pop(context, _ml),
        ),
      ],
    );
  }
}

/// Today's drinks. A removed one stays in the list, to be put back.
class _LogSheet extends StatefulWidget {
  const _LogSheet();

  @override
  State<_LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<_LogSheet> {
  late final _entries = [...context.read<WaterProvider>().entries];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final kept = {for (final e in water.entries) e.id};
    if (_entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 24),
        child: Text(l.noWaterYet, style: const TextStyle(fontSize: 20)),
      );
    }
    return Column(
      children: [
        for (final entry in _entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Opacity(
                  opacity: kept.contains(entry.id) ? 1 : 0.35,
                  child: ObjectArt(vesselFor(entry.amountMl), size: 60),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.mlAmount(entry.amountMl),
                        style: TextStyle(
                          fontSize: 22,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          decoration: kept.contains(entry.id)
                              ? null
                              : TextDecoration.lineThrough,
                        ),
                      ),
                      Text(
                        clockTime(entry.createdAt),
                        style: const TextStyle(fontSize: 17, height: 1.25),
                      ),
                    ],
                  ),
                ),
                Pressable(
                  label:
                      '${kept.contains(entry.id) ? l.delete : l.undo} '
                      '${l.mlAmount(entry.amountMl)}',
                  radius: 18,
                  onTap: () => kept.contains(entry.id)
                      ? water.removeEntry(entry.id)
                      : water.restoreEntry(entry),
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: World.water.deep,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: AppIcon(kept.contains(entry.id) ? 'trash' : 'undo'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
