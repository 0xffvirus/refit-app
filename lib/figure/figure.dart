import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../utils/world.dart';
import 'athlete.dart';
import 'lifts.dart';
import 'muscles.dart';

/// One still moment of [lift], cut close, for rows and cards.
class LiftPicture extends StatelessWidget {
  final Lift lift;
  final double size;

  const LiftPicture(this.lift, {super.key, this.size = 72});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: CustomPaint(
        size: Size.square(size),
        painter: _LiftPainter(
          lift,
          (lift.tell, 1),
          FigureColors.of(World.of(context)),
          // The same scale to both sides, so nobody looks squeezed.
          Rect.fromCenter(
            center: lift.crop.center,
            width: lift.crop.longestSide,
            height: lift.crop.longestSide,
          ),
        ),
      ),
    ),
  );
}

/// Where a [LiftView] is in its repetition, and whether it moves by itself.
class LiftPlayer extends ChangeNotifier {
  LiftPlayer(this.lift);

  final Lift lift;
  double _at = 0;
  bool _playing = true;
  double speed = 1;

  /// 0 to 1 is one whole repetition.
  double get at => _at;
  bool get playing => _playing;

  /// Moves it there and holds it, as a finger does.
  set at(double value) {
    _playing = false;
    _at = value.clamp(0, 0.999);
    notifyListeners();
  }

  set playing(bool value) {
    if (value == _playing) return;
    _playing = value;
    notifyListeners();
  }

  void step(double seconds) {
    _at = (_at + seconds * speed / lift.seconds) % 1;
    notifyListeners();
  }
}

/// The figure doing the lift of [player] over and over. With reduced motion it
/// stands still at the far end until a finger moves it.
class LiftView extends StatefulWidget {
  final LiftPlayer player;

  const LiftView(this.player, {super.key});

  @override
  State<LiftView> createState() => _LiftViewState();
}

class _LiftViewState extends State<LiftView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    widget.player.step(dt.clamp(0, 0.05));
  });
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    widget.player.addListener(_run);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(LiftView old) {
    super.didUpdateWidget(old);
    if (old.player == widget.player) return;
    old.player.removeListener(_run);
    widget.player.addListener(_run);
    _start();
  }

  void _start() {
    if (MediaQuery.disableAnimationsOf(context) && widget.player.playing) {
      // Not during a build: others listen to the player too.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.player.at = widget.player.lift.turn;
      });
    } else {
      _run();
    }
  }

  void _run() {
    if (widget.player.playing && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!widget.player.playing && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    widget.player.removeListener(_run);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ListenableBuilder(
      listenable: widget.player,
      builder: (context, _) => CustomPaint(
        size: Size.infinite,
        painter: _LiftPainter(
          widget.player.lift,
          widget.player.lift.moment(widget.player.at),
          FigureColors.of(World.of(context)),
          widget.player.lift.box,
        ),
      ),
    ),
  );
}

class _LiftPainter extends CustomPainter {
  final Lift lift;
  final (double, double) moment;
  final FigureColors colors;
  final Rect view;

  const _LiftPainter(this.lift, this.moment, this.colors, this.view);

  @override
  void paint(Canvas canvas, Size size) {
    final k = min(size.width / view.width, size.height / view.height);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(k)
      ..translate(-view.center.dx, -view.center.dy);
    paintLift(canvas, lift, moment.$1, moment.$2, colors);
  }

  @override
  bool shouldRepaint(_LiftPainter old) =>
      old.lift != lift || old.moment != moment || old.colors != colors;
}

// ── The muscle map ──

enum BodySide { front, back, both }

/// A body with its muscles lit by [levels], 0 to 1. With [onPick] a finger can
/// choose one.
class BodyMap extends StatelessWidget {
  final Map<Muscle, double> levels;
  final BodySide side;
  final double height;

  /// The colour of a muscle that works, when lime would not show.
  final Color? lit;
  final Muscle? picked;
  final ValueChanged<Muscle>? onPick;

  /// What a muscle is called, for screen readers. Needed with [onPick].
  final String Function(Muscle)? name;

  const BodyMap(
    this.levels, {
    super.key,
    this.side = BodySide.both,
    required this.height,
    this.lit,
    this.picked,
    this.onPick,
    this.name,
  });

  static List<Anatomy> _bodies(BodySide side) => [
    if (side != BodySide.back) Anatomy.front,
    if (side != BodySide.front) Anatomy.back,
  ];

  /// The muscle under [at], or the nearest one within a fingertip: that is
  /// wider than a forearm.
  static Muscle? muscleAt(Offset at, Size size, BodySide side) {
    final k = size.height / Anatomy.size.height;
    for (var r = 0.0; r <= 22; r += 5.5) {
      for (var a = 0; a < (r == 0 ? 1 : 12); a++) {
        final p = (at + Offset.fromDirection(a * pi / 6, r)) / k;
        for (final (i, body) in _bodies(side).indexed) {
          final q = p - Offset(i * Anatomy.size.width, 0);
          for (final MapEntry(:key, :value)
              in body.muscles.entries.toList().reversed) {
            if (value.contains(q)) return key;
          }
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bodies = _bodies(side);
    final size =
        Size(Anatomy.size.width * bodies.length, Anatomy.size.height) *
        (height / Anatomy.size.height);
    final map = TweenAnimationBuilder<double>(
      // Starts over when other muscles are lit, so that they fade in.
      key: ValueKey(Object.hashAllUnordered(levels.keys)),
      tween: Tween(begin: onPick == null ? 1 : 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      builder: (context, t, _) => CustomPaint(
        size: size,
        painter: _BodyPainter(
          bodies,
          levels,
          picked,
          World.of(context),
          lit,
          t,
        ),
      ),
    );
    final choose = onPick;
    if (choose == null) return RepaintBoundary(child: map);
    return Stack(
      children: [
        ExcludeSemantics(
          child: GestureDetector(
            onTapUp: (d) {
              final m = muscleAt(d.localPosition, size, side);
              if (m != null) choose(m);
            },
            child: map,
          ),
        ),
        // For screen readers: a button over each muscle.
        for (final (i, body) in bodies.indexed)
          for (final MapEntry(key: m, value: path) in body.muscles.entries)
            if (i == 0 || !bodies.first.muscles.containsKey(m))
              Positioned.fromRect(
                rect: _scaled(path.getBounds(), i, size),
                child: IgnorePointer(
                  child: Semantics(
                    button: true,
                    selected: m == picked,
                    label: name!(m),
                    onTap: () => choose(m),
                  ),
                ),
              ),
      ],
    );
  }

  static Rect _scaled(Rect r, int body, Size size) {
    final k = size.height / Anatomy.size.height;
    final x = body * Anatomy.size.width;
    return Rect.fromLTRB(
      (r.left + x) * k,
      r.top * k,
      (r.right + x) * k,
      r.bottom * k,
    );
  }
}

class _BodyPainter extends CustomPainter {
  final List<Anatomy> bodies;
  final Map<Muscle, double> levels;
  final Muscle? picked;
  final World world;
  final Color? lit;
  final double t;

  const _BodyPainter(
    this.bodies,
    this.levels,
    this.picked,
    this.world,
    this.lit,
    this.t,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final (base, still, hot, low) = world.isDark
        ? (
            const Color(0xFF31362A),
            const Color(0xFF565E49),
            const Color(0xFFCDFF00),
            const Color(0xFF7F9A12),
          )
        : (
            const Color(0xFF4C0D2A),
            const Color(0xFF7E3353),
            lit ?? const Color(0xFFCDFF00),
            lit == null
                ? const Color(0xFF8AA414)
                : Color.lerp(lit, const Color(0xFF4C0D2A), 0.4)!,
          );
    canvas.scale(size.height / Anatomy.size.height);
    for (final body in bodies) {
      final pen = Pen(canvas);
      for (final path in body.body) {
        pen(path, base);
      }
      for (final path in body.quiet) {
        pen(path, still);
      }
      for (final MapEntry(key: m, value: path) in body.muscles.entries) {
        final level = levels[m] ?? 0;
        pen(
          path,
          level <= 0
              ? still
              : Color.lerp(still, Color.lerp(low, hot, level.clamp(0, 1)), t)!,
        );
      }
      if (body.muscles[picked] case final path?) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..color = world.ink,
        );
      }
      canvas.translate(Anatomy.size.width, 0);
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.levels != levels ||
      old.picked != picked ||
      old.world != world ||
      old.t != t;
}
