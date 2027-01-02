import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/pet_service.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';

/// One of the things an answer can be about, such as a glass of water.
typedef AskOption = ({
  String art,
  double size,
  String name,
  String note,
  String yes,
});

/// What he does when the answer is yes.
enum Deed { drink, eat, gym, read, run, cheer }

/// What a card shows.
class AskFace {
  final World world;
  final String question;
  final String note;
  final String yes;
  final String later;

  /// What stands in front of him. One is simply there, more can be chosen from.
  final List<AskOption> options;
  final Deed deed;

  /// Quran, prayer and Ramadan: their own place, without him.
  final bool sacred;

  /// Whether the card can be thrown to say yes.
  final bool throwable;

  const AskFace({
    required this.world,
    required this.question,
    this.note = '',
    required this.yes,
    required this.later,
    required this.options,
    this.deed = Deed.cheer,
    this.sacred = false,
    this.throwable = true,
  });
}

/// What the question turns into once it is answered.
typedef Answer = ({String big, String small});

/// A question over the whole screen. Answer with a tap, or throw the card with
/// the reading direction for yes and against it for later.
class AskCard extends StatefulWidget {
  final AskFace face;

  /// Logs it. Null when nothing was logged, which brings the card back.
  final Future<Answer?> Function(int option) onYes;
  final VoidCallback onLater;

  /// The card is on its way out: the next one can come.
  final VoidCallback onLeaving;

  /// The card is off the screen.
  final VoidCallback onGone;
  final VoidCallback onBusy;

  /// He was tapped.
  final VoidCallback onPet;

  /// Nothing was logged, so the question stays.
  final VoidCallback onKept;

  /// Where he has room to ask, below the day bar.
  final double top;

  /// Brought back by undo: it returns from the side it left.
  final bool returning;

  /// It is late: he nods off while the question waits.
  final bool sleepy;

  const AskCard({
    super.key,
    required this.face,
    required this.onYes,
    required this.onLater,
    required this.onLeaving,
    required this.onGone,
    required this.onBusy,
    required this.onPet,
    required this.onKept,
    required this.top,
    this.returning = false,
    this.sleepy = false,
  });

  @override
  State<AskCard> createState() => _AskCardState();
}

class _AskCardState extends State<AskCard> with SingleTickerProviderStateMixin {
  static const _ground = 566.0;
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 300,
    damping: 27,
  );

  /// How far the card is moved, positive in the reading direction.
  late final _x = AnimationController.unbounded(vsync: this);
  late final _pet = Pet(
    x: 282,
    y: _ground + 8,
    scale: 1.05,
    flip: true,
    instead: null,
  );

  late int _chosen = widget.face.options.length ~/ 2;
  bool _busy = false;
  bool _given = false;
  bool _gone = false;
  Answer? _answer;
  late Timer _nod;

  AskFace get _face => widget.face;
  bool get _calm => MediaQuery.disableAnimationsOf(context);
  double get _side =>
      Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;

  @override
  void initState() {
    super.initState();
    if (widget.returning) {
      _x.value = -480;
      _x.animateWith(SpringSimulation(_spring, -480, 0, 0));
    }
    _nod = Timer(const Duration(seconds: 3), _nodOff);
  }

  /// While a question waits late at night, he nods off now and then.
  void _nodOff() {
    _nod = Timer(const Duration(seconds: 11), _nodOff);
    if (widget.sleepy &&
        !_busy &&
        !_calm &&
        !_face.sacred &&
        !_pet.busy &&
        TickerMode.valuesOf(context).enabled) {
      _pet.act(PetAct.doze);
    }
  }

  @override
  void dispose() {
    _nod.cancel();
    _x.dispose();
    _pet.dispose();
    super.dispose();
  }

  Future<void> _yes([double speed = 0]) async {
    if (_busy) return;
    _busy = true;
    widget.onBusy();
    HapticFeedback.lightImpact();
    _pet.hold(const {});
    final answer = await widget.onYes(_chosen);
    if (!mounted) return;
    if (answer == null) {
      _busy = false;
      widget.onKept();
      _back(speed);
      return;
    }
    setState(() {
      _answer = answer;
      _given = true;
    });
    _back(speed * 0.3);
    await Future<void>.delayed(Duration(milliseconds: _calm ? 900 : _act()));
    if (mounted) _leave(1, 0);
  }

  /// He does it with you. Returns how long to watch, in milliseconds.
  int _act() {
    if (_face.sacred) return 1500;
    final art = _face.options.isEmpty ? null : _face.options[_chosen].art;
    switch (_face.deed) {
      case Deed.drink:
        _pet.act(PetAct.drink, item: art);
      case Deed.eat:
        _pet.act(PetAct.eat, item: art);
      case Deed.gym:
        _pet.act(PetAct.gym);
        return 1450;
      case Deed.cheer:
        _pet.act(PetAct.cheer);
      case Deed.read:
        _pet.be(Habitually.read);
        return 1500;
      case Deed.run:
        _pet.be(Habitually.run);
        return 1300;
    }
    return 1250;
  }

  void _later([double speed = 0]) {
    if (_busy) return;
    _busy = true;
    widget.onBusy();
    HapticFeedback.selectionClick();
    widget.onLater();
    _leave(-1, speed);
  }

  Future<void> _leave(double side, double speed) async {
    if (_gone) return;
    _gone = true;
    widget.onLeaving();
    if (!_calm) {
      await _x
          .animateWith(
            SpringSimulation(
              _spring,
              _x.value,
              side * 900,
              speed == 0 ? side * 900 : speed,
            ),
          )
          .timeout(const Duration(milliseconds: 420), onTimeout: () {})
          .catchError((_) {});
    }
    if (mounted) widget.onGone();
  }

  void _back([double speed = 0]) {
    if (_x.value == 0 && speed == 0) return;
    if (_calm) {
      _x.value = 0;
    } else {
      _x.animateWith(SpringSimulation(_spring, _x.value, 0, speed));
    }
  }

  void _dragged(DragUpdateDetails d) {
    if (_busy) return;
    _x.value += d.delta.dx * _side;
    _pet.hold({Joint.lean: (-_x.value / 20).clamp(-10, 10)});
  }

  void _released(DragEndDetails d) {
    if (_busy) return;
    _pet.hold(const {});
    final speed = d.velocity.pixelsPerSecond.dx * _side;
    final to = _x.value + speed * 0.16;
    if (to > 130 && _face.throwable) {
      _yes(speed);
    } else if (to < -130) {
      _later(speed);
    } else {
      _back(speed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final world = _face.world;
    return AnimatedBuilder(
      animation: _x,
      builder: (context, child) => Transform(
        alignment: const Alignment(0, 1.4),
        transform: Matrix4.translationValues(_x.value * _side, 0, 0)
          ..rotateZ(_x.value * _side * 0.00045),
        child: child,
      ),
      child: GestureDetector(
        // He wakes up, to lean with the card.
        onHorizontalDragStart: (_) {
          if (!_busy) _pet.be(Habitually.idle);
        },
        onHorizontalDragUpdate: _dragged,
        onHorizontalDragEnd: _released,
        onHorizontalDragCancel: _back,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(44),
          ),
          child: InWorld(
            world,
            child: LayoutBuilder(
              builder: (context, box) {
                final k = min(box.maxWidth / 390, box.maxHeight / 690);
                // A short question stands beside his ear, a long one above it.
                final petTop =
                    box.maxHeight -
                    (_face.question.length > 20 && !_face.sacred ? 440 : 352) *
                        k;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _face.sacred
                            ? _PlacePainter(world, k)
                            : _HillPainter(world, k, mirror: _side < 0),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 690 * k,
                      child: FittedBox(
                        child: SizedBox(
                          width: 390,
                          height: 690,
                          child: _scene(),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: 22,
                      end: 22,
                      top: widget.top,
                      height: max(96, petTop - widget.top),
                      child: _words(),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: _answers(),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _words() {
    final arabic = _side < 0;
    final answer = _answer;
    final option = _face.options.length > 1 ? _face.options[_chosen] : null;
    return Semantics(
      liveRegion: answer != null,
      child: AnimatedSwitcher(
        duration: Duration(milliseconds: _calm ? 0 : 260),
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(a),
            child: child,
          ),
        ),
        layoutBuilder: (now, old) => Stack(
          alignment: AlignmentDirectional.topStart,
          children: [...old, ?now],
        ),
        child: FittedWords(
          key: ValueKey(answer != null),
          title: answer?.big ?? _face.question,
          note: answer?.small ?? option?.note ?? _face.note,
          size: arabic ? 58 : 76,
          arabic: arabic,
          beside: _face.sacred || !_pet.here ? 0 : 120,
        ),
      ),
    );
  }

  Widget _answers() => IgnorePointer(
    ignoring: _busy,
    child: ExcludeSemantics(
      excluding: _given,
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: BigButton(
              _face.later,
              quiet: true,
              color: _face.world.field,
              onPressed: _later,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: BigButton(
              _face.options.length > 1 ? _face.options[_chosen].yes : _face.yes,
              onPressed: _yes,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _scene() {
    final off = context.watch<PetService>().mode == PetMode.off;
    final alone = off && !_face.sacred ? 103.0 : 0.0;
    final options = _face.options;
    if (_face.sacred) {
      return Stack(
        children: [
          Positioned(
            left: 195 - 42,
            top: 352,
            child: _Lamp(lit: _given),
          ),
          if (options.isNotEmpty)
            Positioned(
              left: 195 - 88,
              top: _ground + 6 - 176 * 112 / 120,
              child: ObjectArt(options.first.art, size: 176),
            ),
        ],
      );
    }
    // The chosen one stands in front, and the others wait behind it.
    const places = [
      (92.0, 14.0, 1.16),
      (34.0, -34.0, 0.62),
      (150.0, -36.0, 0.62),
    ];
    final order = [
      _chosen,
      for (var i = 0; i < options.length; i++)
        if (i != _chosen) i,
    ];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        PositionedDirectional(
          end: 20,
          top: 300,
          width: 180,
          height: 280,
          child: Semantics(
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _busy || !_pet.here
                  ? null
                  : () {
                      _pet.act(PetAct.poke);
                      widget.onPet();
                    },
            ),
          ),
        ),
        Positioned.fill(child: IgnorePointer(child: PetView(_pet))),
        for (final (k, i) in order.indexed.toList().reversed)
          _thing(
            i,
            options.length == 1 ? (92.0, 6.0, 1.12) : places[k],
            alone: alone,
            taken: _given && i == _chosen,
          ),
      ],
    );
  }

  Widget _thing(
    int i,
    (double, double, double) place, {
    required double alone,
    required bool taken,
  }) {
    final option = _face.options[i];
    final many = _face.options.length > 1;
    final (x, y, z) = place;
    final size = 120 * z * option.size * 1.25;
    final free = !_pet.here;
    final still = Duration(milliseconds: _calm ? 0 : 360);
    return AnimatedPositionedDirectional(
      key: ValueKey(i),
      duration: still,
      curve: Curves.easeOutBack,
      start: x + alone - size / 2,
      top:
          _ground +
          y -
          size * 112 / 120 -
          // With nobody to take it, it lifts by itself.
          (taken && free && !_calm ? 46 : 0),
      width: size,
      height: size,
      child: AnimatedOpacity(
        opacity: taken && !free && !_calm ? 0 : 1,
        duration: const Duration(milliseconds: 140),
        child: many
            ? Pressable(
                label: option.name,
                selected: i == _chosen,
                onTap: _busy
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _chosen = i);
                        _pet.kick(Joint.eF, 5);
                      },
                child: ObjectArt(option.art, size: size),
              )
            : ObjectArt(option.art, size: size),
      ),
    );
  }
}

/// A headline and its note, as large as fits the space they get.
class FittedWords extends StatelessWidget {
  final String title;
  final String note;
  final double size;
  final bool arabic;

  /// Kept free beside the note, for his ear.
  final double beside;

  const FittedWords({
    super.key,
    required this.title,
    required this.note,
    required this.size,
    required this.arabic,
    this.beside = 0,
  });

  TextStyle _titleStyle(double size) => TextStyle(
    fontSize: size,
    height: arabic ? 1.25 : 0.88,
    letterSpacing: arabic ? 0 : size * -0.035,
    fontWeight: FontWeight.w800,
  );

  TextStyle get _noteStyle =>
      TextStyle(fontSize: 22, height: arabic ? 1.4 : 1.25);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final base = DefaultTextStyle.of(context).style;
      final scaler = MediaQuery.textScalerOf(context);
      final direction = Directionality.of(context);
      final gap = arabic ? 2.0 : 12.0;
      double height(String text, TextStyle style, int lines, [double off = 0]) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: base.merge(style)),
          textDirection: direction,
          textScaler: scaler,
          maxLines: lines,
        )..layout(maxWidth: box.maxWidth - off);
        // A word that breaks in the middle is too large as well.
        final words = TextPainter(
          text: TextSpan(text: text, style: base.merge(style)),
          textDirection: direction,
          textScaler: scaler,
        )..layout();
        final fits =
            !painter.didExceedMaxLines &&
            words.minIntrinsicWidth <= box.maxWidth - off;
        final result = fits ? painter.height : double.infinity;
        painter.dispose();
        words.dispose();
        return result;
      }

      var fit = size;
      final below = note.isEmpty
          ? 0.0
          : min(height(note, _noteStyle, 2, beside), 70.0) + gap;
      while (fit > 22 &&
          height(title, _titleStyle(fit), 3) + below > box.maxHeight) {
        fit -= 2;
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: _titleStyle(fit),
              ),
            ),
          ),
          if (note.isNotEmpty) ...[
            SizedBox(height: gap),
            Padding(
              padding: EdgeInsetsDirectional.only(end: beside),
              child: Text(
                note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _noteStyle,
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// Hangs in the arch and is lit by the answer.
class _Lamp extends StatelessWidget {
  final bool lit;

  const _Lamp({required this.lit});

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return CustomPaint(
      size: const Size.square(84),
      painter: _LampPainter(world, lit),
    );
  }
}

class _LampPainter extends CustomPainter {
  final World world;
  final bool lit;

  _LampPainter(this.world, this.lit);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120);
    Drawing.object('lantern').paint(canvas, world, lit: lit);
  }

  @override
  bool shouldRepaint(_LampPainter old) => old.lit != lit || old.world != world;
}

/// The ground he stands on, across the whole card.
class _HillPainter extends CustomPainter {
  final World world;
  final double k;
  final bool mirror;

  _HillPainter(this.world, this.k, {required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas
      ..translate(0, size.height - 690 * k)
      ..scale(size.width / 390, k)
      ..drawPath(
        svgPath('M0 520C90 500 220 544 390 516V700H0Z'),
        Paint()..color = world.deep,
      );
  }

  @override
  bool shouldRepaint(_HillPainter old) =>
      old.world != world || old.k != k || old.mirror != mirror;
}

/// An arch with a lamp: the place for Quran and prayer.
class _PlacePainter extends CustomPainter {
  final World world;
  final double k;

  _PlacePainter(this.world, this.k);

  @override
  void paint(Canvas canvas, Size size) {
    final deep = Paint()..color = world.deep;
    canvas
      ..translate(size.width / 2 - 195 * k, size.height - 690 * k)
      ..scale(k)
      ..drawPath(svgPath('M68 546V439A127 127 0 0 1 322 439V546Z'), deep)
      ..drawPath(
        svgPath('M82 546V439A113 113 0 0 1 308 439V546Z'),
        Paint()..color = world.light,
      )
      ..drawRect(const Rect.fromLTWH(-2000, 546, 4390, 200), deep)
      ..drawLine(
        const Offset(195, 326),
        const Offset(195, 358),
        Paint()
          ..color = world.deeper
          ..strokeWidth = 5,
      );
  }

  @override
  bool shouldRepaint(_PlacePainter old) => old.world != world || old.k != k;
}
