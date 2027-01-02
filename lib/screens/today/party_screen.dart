import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/food_art.dart';
import '../../utils/habit_icons.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_scene.dart';
import '../workout/workout_bits.dart';
import 'ask_card.dart' show FittedWords;

typedef DayCard = ({World world, String art, String name});

/// What was done today, as the cards in his hand. Prayer is never one of his
/// cards: a day of nothing else has its own, and he is not there.
({List<DayCard> cards, bool sacred}) cardsOf(
  BuildContext context,
  DateTime today,
) {
  final l = AppLocalizations.of(context);
  final habits = context.read<HabitProvider>();
  final water = context.read<WaterProvider>();
  final food = context.read<FoodProvider>();
  final done = [
    for (final h in habits.habits)
      if (habits.isHabitCompletedOnDate(h.id, today)) h,
  ];
  bool prayer(Habit h) => isPrayer(h.icon, h.name);
  final sacred = done.every(prayer);
  return (
    sacred: sacred,
    cards: [
      for (final h in done)
        if (sacred || !prayer(h))
          (world: habitWorld(h), art: habitArt(h.icon, h.name), name: h.name),
      if (water.totalMl > 0) (world: World.water, art: 'big', name: l.water),
      if (food.entries.isNotEmpty && isSameDay(food.date, today))
        (world: World.food, art: foodArt(food.entries.last.name), name: l.food),
    ].take(5).toList(),
  );
}

/// The last habit of the day is done: he throws the whole day open around him
/// like cards, and sits down in the middle of it. Closes by itself when the
/// day is not done any more.
class PartyScreen extends StatefulWidget {
  const PartyScreen({super.key});

  static Route<void> route() => PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (_, _, _) => const PartyScreen(),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  );

  @override
  State<PartyScreen> createState() => _PartyScreenState();
}

class _PartyScreenState extends State<PartyScreen>
    with SingleTickerProviderStateMixin {
  static const _length = 3400;

  /// Where the cards turn, in a scene of this height that is 390 wide.
  static const _tall = 504.0, _pivot = 360.0;

  static const _closed = {
    Joint.nx: 40.0, Joint.ny: -96.0, Joint.fx: 70.0, Joint.fy: -98.0, //
    Joint.lid: 0.02, Joint.head: 6.0,
  };
  static const _thrown = {
    Joint.nx: -84.0, Joint.ny: -176.0, Joint.fx: 124.0, Joint.fy: -178.0, //
    Joint.nb: -1.0, Joint.fb: 1.0, Joint.no: 1.0, Joint.fo: 1.0,
    Joint.eF: 1.0, Joint.mo: 0.5, Joint.sm: 1.0, Joint.lid: 0.9,
    Joint.sq: 1.05,
  };

  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _length),
  )..addListener(_cue);
  final _pet = Pet(x: 195, y: _pivot + 24, scale: 1.04, instead: null);

  late final DateTime _day = context.read<HabitProvider>().today;
  late final _hand = cardsOf(context, _day);
  bool _begun = false, _closing = false;
  int _cued = 0;

  /// What he does when, in milliseconds.
  late final List<(int, VoidCallback)> _cues = [
    (0, () => _pet.hold(_closed)),
    (420, () => _pet.hold({..._closed, Joint.lid: 1, Joint.sq: 0.82})),
    (
      780,
      () {
        _pet
          ..hold(_thrown)
          ..kick(Joint.y, -260);
        HapticFeedback.mediumImpact();
        if (!_hand.sacred) Sounds.play(Sound.party);
      },
    ),
    (
      2520,
      () => _pet
        ..be(Habitually.sit)
        ..hold(const {
          Joint.low: 0.35, Joint.sm: 1, Joint.lid: 0.66, Joint.px: 0, //
          Joint.py: -0.2,
        }),
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    MediaQuery.disableAnimationsOf(context) ? _time.value = 1 : _time.forward();
  }

  @override
  void dispose() {
    _time.dispose();
    _pet.dispose();
    super.dispose();
  }

  void _cue() {
    while (_cued < _cues.length && _cues[_cued].$1 <= _time.value * _length) {
      _cues[_cued++].$2();
    }
  }

  /// How far something is that starts at [from] and takes [ms].
  double _at(int from, int ms, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_time.value * _length - from) / ms).clamp(0, 1));

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final habits = context.watch<HabitProvider>();
    if (!isSameDay(habits.today, _day) || !habits.isDayDone(_day)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close();
      });
    }
    return AnimatedBuilder(
      animation: _time,
      builder: (context, _) {
        final lime = _time.value * _length >= 2200;
        final world = lime ? World.done : World.wine;
        final button = _at(3100, 300);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: lime ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: World.wine.field,
            extendBody: true,
            bottomNavigationBar: IgnorePointer(
              ignoring: button < 1,
              child: Opacity(
                opacity: button,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - button)),
                  child: Foot(World.done, paint: false, [
                    Expanded(child: BigButton(l.good, onPressed: _close)),
                  ]),
                ),
              ),
            ),
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Seen enough: on to the end of it.
              onTap: () => _time.value = 1,
              child: InWorld(
                world,
                paint: false,
                child: LayoutBuilder(
                  builder: (context, box) => _stage(l, box.biggest),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stage(AppLocalizations l, Size size) {
    final arabic = l.isArabic;
    final k = min(size.width / 390, size.height * 0.6 / _tall);
    // His feet stay clear of the button.
    final foot = 100.0 + max(16, MediaQuery.viewPaddingOf(context).bottom);
    final lift = max(0.0, foot - (_tall - _pivot - 24) * k);
    final sceneTop = size.height - _tall * k - lift;
    final top = max(MediaQuery.viewPaddingOf(context).top, 20) + 20.0;
    final words = _at(2220, 460);
    final lamp = _at(2520, 460, Curves.easeOutBack);
    Widget ground(World world) => Positioned.fill(
      child: ColoredBox(
        color: world.field,
        child: CustomPaint(
          painter: HabitGround(world, 128 * k + lift, mirror: arabic),
        ),
      ),
    );
    return Stack(
      children: [
        ground(World.wine),
        Positioned.fill(
          child: ClipPath(
            clipper: _Pour(
              Offset(size.width / 2, sceneTop + (_pivot - 120) * k),
              _at(1960, 700, Curves.easeInOutCubic),
            ),
            child: Stack(children: [ground(World.done)]),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: lift,
          height: _tall * k,
          child: ExcludeSemantics(
            child: OverflowBox(
              maxWidth: double.infinity,
              child: FittedBox(
                clipBehavior: Clip.none,
                child: SizedBox(
                  width: 390,
                  height: _tall,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ..._fan(arabic),
                      if (!_hand.sacred) Positioned.fill(child: PetView(_pet)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: 24,
          end: 24,
          top: top,
          height: max(80, sceneTop - top - 8),
          child: Opacity(
            opacity: words,
            child: Transform.translate(
              offset: Offset(0, 34 * (1 - words)),
              child: Semantics(
                liveRegion: true,
                value: l.listed(_hand.cards.map((c) => c.name)),
                child: Padding(
                  // Room for the lantern.
                  padding: const EdgeInsetsDirectional.only(end: 84),
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.2,
                    child: FittedWords(
                      title: l.todayIsDone,
                      note: l.restIsYours,
                      size: arabic ? 64 : 80,
                      arabic: arabic,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: 36,
          top: -170 * (1 - lamp),
          child: ExcludeSemantics(child: _Lantern(top, lit: _at(3080, 1) == 1)),
        ),
      ],
    );
  }

  List<Widget> _fan(bool arabic) {
    final cards = _hand.cards, mid = (cards.length - 1) / 2;
    final rise = _at(420, 420);
    return [
      for (final (i, c) in cards.indexed)
        Positioned(
          left: 195 - 57,
          bottom: _tall - _pivot - 20,
          width: 114,
          height: 372,
          child: Opacity(
            opacity: rise > 0 ? 1 : 0,
            child: Transform.translate(
              offset: Offset(0, 240 * (1 - rise)),
              child: Transform.rotate(
                alignment: Alignment.bottomCenter,
                angle:
                    (arabic ? -1 : 1) *
                    (i - mid) *
                    21 *
                    pi /
                    180 *
                    (_at(
                          780 + ((i - mid).abs() * 60).round(),
                          620,
                          Curves.easeOutBack,
                        ) +
                        0.08 * _at(1960, 500)),
                child: _card(c, sin(pi * _at(1400 + i * 95, 380))),
              ),
            ),
          ),
        ),
    ];
  }

  /// [up] is how far its object has jumped.
  Widget _card(DayCard card, double up) => InWorld(
    card.world,
    paint: false,
    child: Container(
      decoration: BoxDecoration(
        color: card.world.field,
        borderRadius: BorderRadius.circular(30),
      ),
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
      child: Column(
        children: [
          Text(
            card.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: card.world.ink,
            ),
          ),
          const SizedBox(height: 8),
          Transform.translate(
            offset: Offset(0, -16 * up),
            child: Transform.scale(
              scale: 1 + 0.16 * up,
              child: ObjectArt(card.art, size: 76),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The lime that runs over everything from where he stands.
class _Pour extends CustomClipper<Path> {
  final Offset from;
  final double t;

  const _Pour(this.from, this.t);

  @override
  Path getClip(Size size) => Path()
    ..addOval(
      Rect.fromCircle(
        center: from,
        radius: t * (Offset(size.width, size.height)).distance,
      ),
    );

  @override
  bool shouldReclip(_Pour old) => old.t != t || old.from != from;
}

/// Comes down on its cord and is lit last.
class _Lantern extends StatelessWidget {
  final double cord;
  final bool lit;

  const _Lantern(this.cord, {required this.lit});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(64, cord + 60),
    painter: _LanternPainter(World.of(context), cord, lit),
  );
}

class _LanternPainter extends CustomPainter {
  final World world;
  final double cord;
  final bool lit;

  const _LanternPainter(this.world, this.cord, this.lit);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(
        Rect.fromLTRB(30, -40, 34, cord + 4),
        Paint()..color = world.ink,
      )
      ..translate(0, cord)
      ..scale(64 / 120);
    Drawing.object('lantern').paint(canvas, world, lit: lit);
  }

  @override
  bool shouldRepaint(_LanternPainter old) =>
      old.world != world || old.lit != lit || old.cord != cord;
}
