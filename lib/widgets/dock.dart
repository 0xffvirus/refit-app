import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../art/drawing.dart';
import '../l10n/app_localizations.dart';
import '../services/parts.dart';
import '../services/pet_service.dart';
import '../pet/pet_view.dart';
import '../services/sounds.dart';
import '../utils/world.dart';

/// What the + splits into.
enum Drop {
  water('drop', World.water),
  food('food', World.food),
  tell('mic', World.done),
  habit('habit', World.calm),
  workout('train', World.move);

  final String icon;
  final World world;

  const Drop(this.icon, this.world);
}

/// The bar at the bottom, with a tab for each part that is shown. The + at its
/// end is a drop that splits into what can be logged: tap it and choose, or
/// slide to one and let go.
class Dock extends StatefulWidget {
  static const _height = 72.0;

  /// The + and his ears stand out above the bar.
  static double spaceOf(BuildContext context) => _bottomOf(context) + 92;

  static double _bottomOf(BuildContext context) =>
      max(14, MediaQuery.viewPaddingOf(context).bottom - 14);

  /// Today, food, workout and progress. The same whether they are shown or not.
  final int index;
  final ValueChanged<int> onTab;
  final ValueChanged<Drop> onDrop;

  /// The world behind the bar, which tints it.
  final World world;

  /// Whether he can be told things in words.
  final bool canTell;

  const Dock({
    super.key,
    required this.index,
    required this.onTab,
    required this.onDrop,
    this.world = World.night,
    this.canTell = false,
  });

  @override
  State<Dock> createState() => _DockState();
}

class _Ball {
  final Drop drop;
  final Offset home;
  final double size;
  Offset at = Offset.zero, speed = Offset.zero;
  double r = 26, grow = 0;

  _Ball(this.drop, this.home, this.size);
}

class _DockState extends State<Dock> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _moved = ValueNotifier(0);
  Duration _last = Duration.zero;

  late List<_Ball> _balls;
  bool _open = false;
  _Ball? _aim;
  Offset _pull = Offset.zero;
  bool _pressed = false;
  bool _wasOpen = false;
  bool _slid = false;

  bool get _calm => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watch<Parts>();
    _place();
  }

  @override
  void didUpdateWidget(Dock old) {
    super.didUpdateWidget(old);
    if (old.canTell != widget.canTell) _place();
  }

  void _place() {
    final parts = context.read<Parts>();
    final side = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final beside = [
      for (final (drop, part) in const [
        (Drop.water, AppPart.water),
        (Drop.food, AppPart.food),
        (Drop.habit, AppPart.habits),
        (Drop.workout, AppPart.workout),
      ])
        if (parts.shows(part)) drop,
    ];
    // Around the corner, for the thumb. They fit 320 wide.
    final spots = widget.canTell
        ? const [
            [(-6.0, -112.0)],
            [(-152.0, -30.0), (-6.0, -112.0)],
            [(-200.0, -62.0), (-108.0, -24.0), (-6.0, -112.0)],
            [(-200.0, -62.0), (-108.0, -24.0), (-4.0, -96.0), (-8.0, -186.0)],
          ]
        : const [
            [(-82.0, -92.0)],
            [(-118.0, -26.0), (-6.0, -112.0)],
            [(-122.0, -20.0), (-98.0, -114.0), (-4.0, -112.0)],
            [(-122.0, -20.0), (-190.0, -84.0), (-98.0, -124.0), (-4.0, -112.0)],
          ];
    final r = beside.length > 2 ? 39.0 : 44.0;
    _aim = null;
    _balls = [
      if (widget.canTell)
        _Ball(
          Drop.tell,
          beside.isEmpty
              ? Offset(-82 * side, -100)
              : Offset((beside.length > 2 ? -112 : -120) * side, -142),
          55,
        ),
      for (final (i, drop) in beside.indexed)
        if (spots[beside.length - 1][i] case final spot)
          _Ball(drop, Offset(spot.$1 * side, spot.$2), r),
    ];
    if (_open) _jump();
  }

  /// Where [drop] lands on the screen, and its size.
  @visibleForTesting
  (Offset, double) spotOf(Drop drop) {
    final ball = _balls.firstWhere((b) => b.drop == drop);
    final box = context.findRenderObject()! as RenderBox;
    return (
      box.localToGlobal(
        Offset(
              _originX(box.size.width),
              box.size.height - Dock._bottomOf(context) - _rise,
            ) +
            ball.home,
      ),
      ball.size,
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    _moved.dispose();
    super.dispose();
  }

  /// The middle of the +: how far above the bottom of the bar, and from the
  /// start of the screen.
  static const _rise = Dock._height - 28;

  double _originX(double width) =>
      Directionality.of(context) == TextDirection.rtl ? 58 : width - 58;

  // ── Motion ──

  void _run() {
    if (_calm) {
      _jump();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _jump() {
    for (final b in _balls) {
      b
        ..at = _open ? b.home : Offset.zero
        ..r = _open ? b.size : 26
        ..speed = Offset.zero
        ..grow = 0;
    }
    _pull = Offset.zero;
    _moved.value++;
  }

  void _tick(Duration now) {
    final dt = min(0.032, (now - _last).inMicroseconds / 1e6);
    _last = now;
    var busy = false;
    final k = _open ? 330.0 : 420.0, c = _open ? 25.0 : 36.0;
    for (final b in _balls) {
      final aimed = _aim == b;
      final to = _open ? b.home * (aimed ? 1.03 : 1) : Offset.zero;
      final size = !_open
          ? 26.0
          : b.size *
                (aimed
                    ? 1.16
                    : _aim != null
                    ? 0.95
                    : 1);
      b
        ..speed += ((to - b.at) * k - b.speed * c) * dt
        ..at += b.speed * dt
        ..grow += ((size - b.r) * k - b.grow * c) * dt
        ..r += b.grow * dt;
      if (b.speed.distance > 2 ||
          (to - b.at).distance > 0.3 ||
          b.grow.abs() > 2 ||
          (size - b.r).abs() > 0.3) {
        busy = true;
      } else {
        b
          ..at = to
          ..r = size
          ..speed = Offset.zero
          ..grow = 0;
      }
    }
    final pull = (_aim?.home ?? Offset.zero) * 0.07;
    _pull += (pull - _pull) * min(1, dt * 20);
    if ((pull - _pull).distance > 0.3) {
      busy = true;
    } else {
      _pull = pull;
    }
    _moved.value++;
    if (!busy) _ticker.stop();
  }

  // ── Choosing ──

  void _show(bool open) {
    if (_open == open) return;
    if (open) {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      Sounds.play(Sound.pop);
    }
    setState(() {
      _open = open;
      if (!open) _aim = null;
    });
    _run();
  }

  void _aimAt(_Ball? b) {
    if (b == _aim) return;
    if (b != null) HapticFeedback.selectionClick();
    setState(() => _aim = b);
    _run();
  }

  void _choose(_Ball b) {
    _show(false);
    widget.onDrop(b.drop);
  }

  /// The drop under the finger, which is at [p] from the middle of the +.
  _Ball? _near(Offset p) {
    _Ball? best;
    var distance = 20.0;
    for (final b in _balls) {
      final d = (b.home - p).distance - b.size;
      if (d < distance) (best, distance) = (b, d);
    }
    return best;
  }

  static const _middle = Offset(38, 38);

  void _down(PointerDownEvent e) {
    _wasOpen = _open;
    _slid = false;
    setState(() => _pressed = true);
    _show(true);
  }

  void _move(PointerMoveEvent e) {
    final p = e.localPosition - _middle;
    if (p.distance > 14) _slid = true;
    if (_slid) _aimAt(_near(p));
  }

  void _up(PointerUpEvent e) {
    final p = e.localPosition - _middle;
    final near = _near(p);
    setState(() => _pressed = false);
    if (_slid && near != null) {
      _choose(near);
    } else if (_wasOpen || (_slid && p.distance > 60)) {
      _show(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hasPet = context.watch<PetService>().mode != PetMode.off;
    final bottom = Dock._bottomOf(context);
    final time = Duration(milliseconds: _calm ? 0 : 200);

    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (_, _) => _show(false),
      child: InWorld(
        World.night,
        paint: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_open,
                child: Semantics(
                  label: _open ? l.close : null,
                  button: _open,
                  child: GestureDetector(
                    onTap: () => _show(false),
                    child: AnimatedOpacity(
                      opacity: _open ? 0.86 : 0,
                      duration: time,
                      child: const ColoredBox(color: Color(0xFF0A0C08)),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: bottom + 292,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _open ? 1 : 0,
                  duration: time,
                  child: ExcludeSemantics(
                    excluding: !_open,
                    child: _Say(
                      title: _aim == null
                          ? l.whatDidYouDo
                          : _dropName(context, _aim!.drop),
                      hint: _aim == null
                          ? l.slideToOne(
                              widget.canTell ? petName(context) : null,
                            )
                          : l.dropHint(_aim!.drop.name),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: bottom,
              height: Dock._height + 30,
              child: IgnorePointer(
                ignoring: _open,
                child: ExcludeSemantics(
                  excluding: _open,
                  child: AnimatedOpacity(
                    opacity: _open ? 0 : 1,
                    duration: time,
                    child: AnimatedScale(
                      scale: _open ? 0.95 : 1,
                      duration: time,
                      child: _bar(l, hasPet),
                    ),
                  ),
                ),
              ),
            ),
            // Sized so that the drops can be touched where they land.
            if (_balls.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: bottom + _rise - 60,
                height: 320,
                child: ListenableBuilder(
                  listenable: _moved,
                  builder: (context, _) => _goo(l, hasPet),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bar(AppLocalizations l, bool hasPet) {
    final parts = context.read<Parts>();
    final world = widget.world;
    final color = switch (world) {
      World.night => const Color(0xD1323728),
      World.wine => const Color(0xD6240414),
      _ => world.ink.withValues(alpha: 0.86),
    };
    Widget tab(int i, String icon, String label) => Expanded(
      child: _Tab(
        icon: icon,
        label: label,
        hole: Color.alphaBlend(color, world.field),
        selected: widget.index == i,
        ears: hasPet,
        onTap: () => widget.onTab(i),
      ),
    );
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: Dock._height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                color: color,
              ),
            ),
          ),
        ),
        Positioned(
          left: 8,
          right: 8,
          bottom: 7,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              tab(0, 'today', l.today),
              if (parts.shows(AppPart.food)) tab(1, 'food', l.food),
              if (parts.shows(AppPart.workout)) tab(2, 'train', l.workout),
              if (parts.hasProgress) tab(3, 'progress', l.progressTab),
              // For the +, which is drawn over the bar.
              if (_balls.isNotEmpty) const SizedBox(width: 82),
            ],
          ),
        ),
      ],
    );
  }

  Widget _goo(AppLocalizations l, bool hasPet) {
    return LayoutBuilder(
      builder: (context, box) {
        final origin = Offset(_originX(box.maxWidth), box.maxHeight - 60);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GooPainter(
                    balls: _balls,
                    aim: _aim,
                    core: _pull,
                    coreSize: _pressed ? 30.5 : 33,
                    origin: origin,
                    repaint: _moved.value,
                  ),
                ),
              ),
            ),
            for (final b in _balls)
              if (b.at.distance > 40)
                Positioned(
                  left: origin.dx + b.at.dx - b.size,
                  top: origin.dy + b.at.dy - b.size,
                  width: b.size * 2,
                  height: b.size * 2,
                  child: Opacity(
                    opacity: ((b.at.distance - 40) / 40).clamp(0, 1),
                    child: Transform.scale(
                      scale: b.r / b.size,
                      child: _pick(l, b, hasPet),
                    ),
                  ),
                ),
            Positioned(
              left: origin.dx - 38 + _pull.dx,
              top: origin.dy - 38 + _pull.dy,
              width: 76,
              height: 76,
              child: Semantics(
                button: true,
                label: _open ? l.close : l.addSomething,
                onTap: () => _show(!_open),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _down,
                  onPointerMove: _move,
                  onPointerUp: _up,
                  onPointerCancel: (_) {
                    setState(() => _pressed = false);
                    _show(false);
                  },
                  // Keeps a slide from scrolling what is behind it.
                  child: GestureDetector(
                    onPanDown: (_) {},
                    child: AnimatedRotation(
                      turns: _open && _aim == null ? 0.125 : 0,
                      duration: Duration(milliseconds: _calm ? 0 : 200),
                      curve: Curves.easeOutCubic,
                      child: const Center(
                        child: AppIcon(
                          'plus',
                          size: 30,
                          color: Color(0xFF1B2A05),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _pick(AppLocalizations l, _Ball b, bool hasPet) {
    final tell = b.drop == Drop.tell;
    return InWorld(
      b.drop.world,
      paint: false,
      child: Semantics(
        button: true,
        label: '${_dropName(context, b.drop)}. ${l.dropHint(b.drop.name)}',
        excludeSemantics: true,
        onTap: () => _choose(b),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _aimAt(b),
          onTapCancel: () => _aimAt(null),
          onTap: () => _choose(b),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (tell && hasPet)
                const PetHead(width: 58)
              else
                AppIcon(
                  b.drop.icon,
                  size: tell ? 34 : 28,
                  color: b.drop.world.ink,
                  hole: b.drop.world.field,
                ),
              const SizedBox(height: 2),
              Text(
                _dropName(context, b.drop),
                textScaler: TextScaler.noScaling,
                maxLines: 1,
                style: TextStyle(
                  fontSize: tell ? 21 : 17,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: b.drop.world.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Say extends StatelessWidget {
  final String title;
  final String hint;

  const _Say({required this.title, required this.hint});

  @override
  Widget build(BuildContext context) {
    final arabic = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: arabic ? 42 : 46,
              height: arabic ? 1.3 : 0.95,
              letterSpacing: arabic ? 0 : -1.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: arabic ? 2 : 10),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String icon;
  final String label;
  final Color hole;
  final bool selected;
  final bool ears;
  final VoidCallback onTap;

  const _Tab({
    required this.icon,
    required this.label,
    required this.hole,
    required this.selected,
    required this.ears,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              width: 46,
              height: 33,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (selected && ears)
                    const Positioned(
                      left: 2,
                      bottom: 31,
                      child: CustomPaint(
                        size: Size(42, 25),
                        painter: _EarsPainter(),
                      ),
                    ),
                  if (selected)
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFFCDFF00),
                          borderRadius: BorderRadius.all(Radius.circular(13)),
                        ),
                      ),
                    ),
                  AppIcon(
                    icon,
                    size: 25,
                    color: selected
                        ? const Color(0xFF1B2A05)
                        : const Color(0xFFFFFDF6),
                    hole: selected ? const Color(0xFFCDFF00) : hole,
                  ),
                ],
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                // The bar has no room to grow.
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.15),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  color: const Color(0xFFFFFDF6),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// His ears over the tab you are on.
class _EarsPainter extends CustomPainter {
  const _EarsPainter();

  static final _far = svgPath(
    'M26 27C24 16 27 7 33 6C40 5 42 12 38 17C36 19 34 16 33 19L32 27Z',
  );
  static final _near = svgPath('M12 27C7 18 4 4 10 1C17-1 23 14 23 27Z');
  static final _inside = svgPath('M14 24C10 16 9 7 11 6C15 6 18 16 18.5 25Z');

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 44);
    final light = Paint()..color = World.night.pet;
    final dark = Paint()..color = World.night.petShade;
    canvas
      ..drawPath(_far, dark)
      ..drawPath(_near, light)
      ..drawPath(_inside, dark);
  }

  @override
  bool shouldRepaint(_EarsPainter old) => false;
}

class _GooPainter extends CustomPainter {
  final List<_Ball> balls;
  final _Ball? aim;
  final Offset core;
  final double coreSize;
  final Offset origin;
  final int repaint;

  _GooPainter({
    required this.balls,
    required this.aim,
    required this.core,
    required this.coreSize,
    required this.origin,
    required this.repaint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(origin.dx, origin.dy);
    final lime = Paint()..color = aim?.drop.world.field ?? World.done.field;
    for (final b in balls) {
      final far = b.at.distance;
      if (far > 8) {
        final reach = aim == b ? 235.0 : 118.0;
        if (_neck(core, coreSize, b.at, b.r, reach) case final path?) {
          canvas.drawPath(path, lime);
        }
      }
      if (far > 2 && far <= 86) canvas.drawCircle(b.at, b.r, lime);
    }
    canvas.drawCircle(core, coreSize, lime);
    for (final b in balls) {
      final shown = ((b.at.distance - 50) / 34).clamp(0.0, 1.0);
      if (shown > 0) {
        canvas.drawCircle(
          b.at,
          b.r,
          Paint()..color = b.drop.world.field.withValues(alpha: shown),
        );
      }
    }
  }

  /// What two drops share while they part: a waist that thins until it snaps.
  static Path? _neck(Offset a, double ar, Offset b, double br, double reach) {
    final d = (b - a).distance;
    if (d < 1 || d > reach) return null;
    final near = (ar + br) * 0.8;
    final k = ((d - near) / (reach - near)).clamp(0.0, 1.0);
    final w = min(ar, br) * 0.8 * pow(1 - k, 1.6) + 2.5;
    final t = 1.05 - 0.5 * k;
    final u = (b - a) / d;
    final mid = (ar + d - br) / 2;
    Offset at(double l, double s) =>
        a + Offset(u.dx * l - u.dy * s, u.dy * l + u.dx * s);
    final from = ar * cos(t), to = d - br * cos(t);
    final fs = ar * sin(t), ts = br * sin(t);
    final c1 = from + (mid - from) * 0.42, c2 = to - (to - mid) * 0.42;
    final path = Path()..moveTo(at(from, fs).dx, at(from, fs).dy);
    void curve(Offset c, Offset p) =>
        path.quadraticBezierTo(c.dx, c.dy, p.dx, p.dy);
    curve(at(c1, w), at(mid, w));
    curve(at(c2, w), at(to, ts));
    path.lineTo(at(to, -ts).dx, at(to, -ts).dy);
    curve(at(c2, -w), at(mid, -w));
    curve(at(c1, -w), at(from, -fs));
    return path..close();
  }

  @override
  bool shouldRepaint(_GooPainter old) => true;
}

String _dropName(BuildContext context, Drop drop) =>
    AppLocalizations.of(context).dropName(drop.name, petName(context));
