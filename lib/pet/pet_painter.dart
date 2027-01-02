import 'dart:math';
import 'package:flutter/material.dart';
import '../art/drawing.dart';
import '../services/pet_service.dart';
import '../utils/world.dart';
import 'pet.dart';

double _lerp(double a, double b, double t) => a + (b - a) * t;
double _rad(double degrees) => degrees * pi / 180;

/// A closed outline that runs smoothly through [points], without a corner.
Path _through(List<Offset> points) {
  final n = points.length;
  Offset at(int i) => points[(i + n) % n];
  // The direction at a point is that from the one before it to the one after.
  Offset along(int i) {
    final d = at(i + 1) - at(i - 1);
    return d.distance == 0 ? d : d / d.distance;
  }

  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 0; i < n; i++) {
    final a = at(i), b = at(i + 1), reach = (b - a).distance * 0.36;
    final c = a + along(i) * reach, d = b - along(i + 1) * reach;
    path.cubicTo(c.dx, c.dy, d.dx, d.dy, b.dx, b.dy);
  }
  return path..close();
}

/// A soft limb along a curve, where [width] gives half its width. Ears, arms
/// and tail are all this shape. Both ends are round.
Path tube(
  Offset a,
  Offset b,
  Offset c,
  double Function(double t) width, [
  int n = 9,
]) {
  final left = <Offset>[], right = <Offset>[];
  late Offset first, last;
  for (var i = 0; i <= n; i++) {
    final t = i / n, u = 1 - t, h = width(t);
    final p = a * (u * u) + b * (2 * u * t) + c * (t * t);
    var d = (b - a) * u + (c - b) * t;
    d = d.distance == 0 ? const Offset(1, 0) : d / d.distance;
    if (i == 0) first = d;
    if (i == n) last = d;
    left.add(p + Offset(-d.dy, d.dx) * h);
    right.add(p + Offset(d.dy, -d.dx) * h);
  }
  // Around the end, from where one side touches the circle to the other.
  Iterable<Offset> end(Offset at, Offset out, double r, double beside) {
    final way =
        (at -
                (out == last
                        ? left[n - 1] + right[n - 1]
                        : left[1] + right[1]) /
                    2)
            .distance;
    final lean = atan2(beside - r, max(way, 0.01)).clamp(-1.2, 1.2);
    return [
      for (var k = 0; k <= 4; k++)
        at +
            Offset.fromDirection(
              out.direction + (pi / 2 - lean) * (1 - k / 2),
              r,
            ),
    ];
  }

  return _through([
    ...left.sublist(1, n),
    ...end(c, last, width(1), width((n - 1) / n)),
    ...right.sublist(1, n).reversed,
    ...end(a, -first, width(0), width(1 / n)),
  ]);
}

/// Widths between these, evenly spaced and without corners.
double Function(double) _widths(List<double> w) => (t) {
  final x = t.clamp(0.0, 1.0) * (w.length - 1);
  final i = min(x.floor(), w.length - 2), k = x - i;
  double at(int i) => w[i.clamp(0, w.length - 1)];
  final a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
  return b +
      0.5 *
          k *
          (c - a + k * (2 * a - 5 * b + 4 * c - d + k * (3 * (b - c) + d - a)));
};

double Function(double) _taper(double a, double b) =>
    (t) => _lerp(a, b, t);

/// A leaf: [base] wide at its foot, [most] in the middle and [tip] at its end.
double Function(double) _leaf(double base, double most, double tip) =>
    (t) => t < 0.44
    ? _lerp(base, most, sin(t / 0.44 * pi / 2))
    : tip + (most - tip) * cos((t - 0.44) / 0.56 * pi / 2);

/// A long foot, from the heel to three toes.
final _footPath = svgPath(
  'M-15-3C-16-12-8-16 2-15C14-14 22-13 29-12C34-17 43-16 45-10.5'
  'C50-13 56-10 56-5.5C61-5 64-1 63 2.5C62 6 58 7 54 7H-4C-11 7-15 3-15-3Z',
);

/// The fold between his foot and his haunch.
final _fold = svgPath(
  'M-14 2C-21-13-13-20.500 1-19.500C13-18.500 22-15 31-11.500L10-6Z',
);
final _toes = svgPath('M43.5-3.5Q46.5-.5 44.5 3M53.5-1.5Q55.5 1 54 4');
final _belly = _through(const [
  Offset(50, -132), Offset(36, -116), Offset(19, -92), Offset(8, -62), //
  Offset(8, -32), Offset(22, -8), Offset(50, 6), Offset(90, 0),
  Offset(100, -60), Offset(80, -120),
]);

/// The end of his tail, along x.
final _tuft = svgPath(
  'M-9-4C2-5 8-15 21-14.5C34-14 42-6 53-1.5C54.5-.8 54.5 1 53 1.6'
  'C42 7 33 14.5 20 14C8 13.500 2 5-9 4C-11 2-11-2-9-4Z',
);
final _tuftTip = svgPath('M26-20L34-9L27-5L37 0L27 5.500L33 10L24 20H70V-20Z');

/// A haunch, around where it turns.
final _haunch = _through(const [
  Offset(-30, 14), Offset(-35, -4), Offset(-27, -23), Offset(-8, -32), //
  Offset(14, -29), Offset(30, -15), Offset(35, 5), Offset(27, 23),
  Offset(6, 32), Offset(-16, 28),
]);

/// Curled up, asleep.
final _curled = _through(const [
  Offset(-60, 1), Offset(-86, -8), Offset(-97, -36), Offset(-84, -72), //
  Offset(-48, -98), Offset(0, -105), Offset(48, -94), Offset(80, -62),
  Offset(88, -24), Offset(74, -2), Offset(30, 2), Offset(-20, 2),
]);

class PetPainter extends CustomPainter {
  final Pet pet;
  final World world;

  /// Mirrors the whole scene, for Arabic.
  final bool mirror;

  PetPainter(this.pet, this.world, {this.mirror = false}) : super(repaint: pet);

  late Canvas _canvas;

  Color get _skin => world.pet;
  Color get _second => world.petShade;
  Color get _third => world.petDark;

  void _fill(Path path, Color color) =>
      _canvas.drawPath(path, Paint()..color = color);

  void _line(Path path, Color color, double width) => _canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );

  /// Paints with its own transform and clip.
  void _group(VoidCallback paint) {
    _canvas.save();
    paint();
    _canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _canvas = canvas;
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final object = pet.instead != null && pet.mode != PetMode.full;
    if (object) _group(_paintThing);
    if (!pet.here) return;
    final p = pet.placed;
    canvas
      ..translate(p.x, pet.y)
      ..scale(pet.flip ? -p.scale : p.scale, p.scale);
    _paintShadow();
    pet.asleep ? _paintCurled() : _paintAwake();
  }

  /// The real object, which hops when something is logged.
  void _paintThing() {
    final small = pet.mode == PetMode.small;
    final k = pet.scale * pet.insteadSize * (small ? 0.92 : 1);
    _canvas
      ..translate(pet.x - (small ? 26 * pet.scale : 0), pet.y)
      ..scale(k);
    _canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 2), width: 148, height: 18),
      Paint()..color = world.shadow,
    );
    final t = pet.thingTime;
    final up = t < 0.35
        ? t / 0.35
        : t < 0.7
        ? 1 - (t - 0.35) / 0.35
        : 0.0;
    final land = t < 0.35
        ? 0.0
        : t < 0.7
        ? (t - 0.35) / 0.35
        : 1 - (t - 0.7) / 0.3;
    final e = Curves.easeInOut.transform(up);
    if (!pet.calm) {
      _canvas
        ..translate(0, -22 * e)
        ..rotate(_rad(pet.thingTilt * e))
        ..scale(1 + 0.05 * land, 1 - 0.05 * land);
    }
    _canvas
      ..scale(2)
      ..translate(-60, -112);
    Drawing.object(pet.thing!).paint(_canvas, world);
  }

  void _paintShadow() {
    if (!pet.shadow) return;
    final k = (1 + pet[Joint.y] / 260).clamp(0.35, 1.0);
    final w = k * (pet.asleep ? 1.5 : 1 + pet[Joint.sit] * 0.14);
    _canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pet[Joint.x] + (pet.asleep ? 14 : 8), 2),
        width: 140 * w,
        height: 18 * k,
      ),
      Paint()..color = world.shadow,
    );
  }

  void _paintCurled() {
    final breath = pet.calm ? 1.0 : 1 + sin(pet.time * 1.5) * 0.022;
    _canvas.scale(1, pet[Joint.sq]);
    _group(() {
      _canvas.scale(2 - breath, breath);
      _fill(_curled, _second);
      _group(() {
        _canvas.clipPath(_curled);
        _fill(_curled.shift(const Offset(9, -6)), _skin);
      });
      _canvas
        ..translate(-22, -37)
        ..scale(1.14);
      _fill(_haunch.shift(const Offset(3, -5)), _second);
      _fill(_haunch, _skin);
    });
    _group(() {
      _canvas.translate(46, 117);
      _group(() {
        _canvas
          ..clipRect(const Rect.fromLTRB(-90, -240, 120, -117))
          ..translate(-5, 5);
        _fill(_head(), _second);
      });
      _paintHead(1);
    });
    // His tail comes round in front, and his nose is on it.
    _fill(
      tube(
        const Offset(-62, -5),
        const Offset(-20, 2),
        const Offset(64, -3),
        _taper(4, 5),
        14,
      ),
      _second,
    );
    _group(() {
      _canvas.translate(68, -4);
      _fill(_tuft, _third);
      _canvas.clipPath(_tuft);
      _fill(_tuftTip, world.petLight);
    });
  }

  void _paintAwake() {
    double j(Joint joint) => pet[joint];
    final t = pet.time, calm = pet.calm;
    final breath = calm ? 0.0 : sin(t * 1.8) * 0.009;
    final sq = max(0.4, j(Joint.sq));
    final sy = sq * (1 + breath), sx = (1 / sqrt(sq)) * (1 + breath);
    final drop = 9 * j(Joint.sit);
    final lean = _rad(j(Joint.lean));
    // From a point on his body to where it is once he leans and squashes.
    Offset body(double x, double y) => Offset(
      x * sx * cos(lean) - y * sy * sin(lean),
      x * sx * sin(lean) + y * sy * cos(lean) + drop,
    );
    void inBody(VoidCallback paint) => _group(() {
      _canvas
        ..translate(0, drop)
        ..rotate(lean)
        ..scale(sx, sy);
      paint();
    });

    _canvas.translate(j(Joint.x), j(Joint.y));
    final hands = (
      near: Offset(j(Joint.nx), j(Joint.ny) + drop * 0.5),
      far: Offset(j(Joint.fx), j(Joint.fy) + drop * 0.5),
    );
    if (pet.lifting && pet.mode == PetMode.full) {
      _paintBar((hands.near + hands.far) / 2);
    }
    if (pet.tail) _paintTail(body);
    final near = _arm(
      body(-12, -103),
      hands.near,
      bend: j(Joint.nb),
      open: j(Joint.no),
      point: j(Joint.ix),
    );
    final far = _arm(
      body(52, -108),
      hands.far,
      bend: j(Joint.fb),
      open: j(Joint.fo),
      far: true,
    );

    _paintLeg(body, near: false);
    _fill(far.arm, _second);
    final torso = _torso();
    inBody(() {
      // The light is in front of him and above: his back and seat are in the
      // shade, and so is what is under his chin.
      _fill(torso, _second);
      _canvas.clipPath(torso);
      final lit = torso.shift(const Offset(10, -6));
      _fill(lit, _skin);
      _group(() {
        _canvas.clipPath(lit);
        _fill(_belly, world.petLight);
      });
      _group(() {
        _canvas.translate(-2, 7);
        _turnHead(sx);
        _fill(_head(), _second);
      });
    });
    if (hands.far.dx < 66 && hands.far.dy > -112) {
      _group(() {
        _canvas.clipPath(far.fore);
        _fill(far.arm, _second);
      });
    }
    inBody(_paintCollar);
    inBody(() => _paintHead(sx));
    _paintLeg(body, near: true);

    _line(far.fingers, _second, 9.5);
    _line(far.knuckles, _third, 2.6);
    if (pet.item case (final name, final k)?) {
      final hold = j(Joint.hold);
      if (hold > 0.01) {
        final at = (hands.near + hands.far) / 2;
        _group(() {
          _canvas
            ..translate(at.dx, at.dy)
            ..rotate(_rad(j(Joint.hr)))
            ..scale(hold * k)
            ..translate(-60, -62);
          Drawing.object(name).paint(_canvas, world);
        });
      }
    }
    if (pet.tool case (final name, final k)?) {
      _group(() {
        _canvas
          ..translate(hands.near.dx, hands.near.dy)
          ..scale(k)
          ..translate(-60, -62);
        Drawing.object(name).paint(_canvas, world);
      });
    }
    // A hanging arm starts below the shade of his chin, not on it. Its own
    // shade starts lower still, or a hairline of it shows at the cut.
    final hangs = hands.near.dy > -95;
    final scarf = pet.outfit == Outfit.scarf ? 9 : 0;
    for (final (path, color, top) in [
      (near.under, _second, -92.0),
      (near.arm, _skin, -100.0),
    ]) {
      _group(() {
        if (hangs) _canvas.clipPath(_beyond(body(-12, top + scarf), pi / 2));
        _fill(path, color);
      });
    }
    _line(near.fingers, _skin, 9.5);
    _line(near.knuckles, _second, 2.6);
  }

  /// From his nape to his seat in one line. The neck goes with the head.
  Path _torso() {
    Offset neck(double x, double y, double k) =>
        _turned(Offset(x, y), const Offset(0, -140), pet[Joint.head] * k);
    return _through([
      neck(-42, -184, 1), neck(-46.6, -162, 1), neck(-43.5, -137, 0.5), //
      const Offset(-48.5, -110), const Offset(-62, -76), const Offset(-66, -44),
      const Offset(-55, -16), const Offset(-28, -3), const Offset(4, 0),
      const Offset(38, -4), const Offset(62, -20), const Offset(71, -50),
      const Offset(65, -84), neck(52, -114, 0.2), neck(42, -140, 0.6),
      neck(30, -176, 1),
    ]);
  }

  /// How wide, how tall and what colour a disc is.
  (double, double, Color) _disc(double kg) => switch (kg) {
    >= 25 => (15.0, 122.0, world.ink),
    >= 20 => (14.0, 122.0, const Color(0xFF2585C9)),
    >= 15 => (13.0, 104.0, const Color(0xFFFFD25E)),
    >= 10 => (12.0, 86.0, const Color(0xFFFFFDF6)),
    >= 5 => (11.0, 64.0, const Color(0xFFFF8A4C)),
    >= 2.5 => (9.0, 48.0, _skin),
    _ => (7.0, 38.0, const Color(0xFFE6D9BF)),
  };

  void _paintBar(Offset at) {
    void box(Rect r, double radius, Color color) => _canvas.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(radius)),
      Paint()..color = color,
    );
    final end =
        146 + pet.plates.fold<double>(0, (sum, kg) => sum + _disc(kg).$1 + 2.5);
    _group(() {
      _canvas.translate(at.dx - 11, at.dy);
      box(Rect.fromLTRB(-end, -5, end, 5), 5, const Color(0xFFCDD2C0));
      box(Rect.fromLTRB(-end, 1, end, 5), 2, const Color(0xFF949B86));
      for (final side in const [-1.0, 1.0]) {
        var x = side > 0 ? 116.0 : 122.0;
        for (final (i, kg) in pet.plates.indexed) {
          final (width, height, color) = _disc(kg);
          final t = i < pet.newPlates
              ? 1.0
              : Curves.easeOutCubic.transform(pet.plateTime);
          final left = (side > 0 ? x : -x - width) + side * 46 * (1 - t);
          box(
            Rect.fromLTWH(left, -height / 2, width, height),
            5,
            color.withValues(alpha: t),
          );
          box(
            Rect.fromLTWH(left + 3, 8 - height / 2, 3, height - 16),
            1.5,
            const Color(0xFFFFFDF6).withValues(alpha: 0.42 * t),
          );
          x += width + 2.5;
        }
        box(
          Rect.fromLTWH(side > 0 ? x + 1 : -x - 9, -10, 8, 20),
          3,
          const Color(0xFFCDFF00),
        );
      }
    });
  }

  void _paintTail(Offset Function(double, double) body) {
    final wag = pet[Joint.wag], air = pet[Joint.air];
    final swing = pet.calm
        ? 0.0
        : sin(pet.time * (1.2 + 1.5 * wag)) * (5 + 7 * wag);
    final a = _rad(-14 + pet[Joint.tail] * 26 + swing);
    final root = body(-40, -20);
    final bend = root + Offset(-72, 17 - air * 30);
    final end = root + Offset(-62 + sin(a) * 80, 8 - cos(a) * 80 - air * 10);
    _fill(tube(root, bend, end, _taper(8.5, 4.6), 12), _second);
    _group(() {
      _canvas
        ..translate(end.dx, end.dy)
        ..rotate((end - bend).direction);
      _fill(_tuft, _third);
      _canvas.clipPath(_tuft);
      _fill(_tuftTip, world.petLight);
    });
  }

  /// A strong thigh and a long foot.
  void _paintLeg(Offset Function(double, double) body, {required bool near}) {
    final sit = pet[Joint.sit], walk = pet[Joint.walk], air = pet[Joint.air];
    final phase = pet.time * 11 + (near ? 0 : pi);
    final x = (near ? -20 : 16) + sit * 40 + walk * sin(phase) * 30 - air * 16;
    final y = -walk * max(0, cos(phase)) * 22 + air * 18;
    final turn = _rad(-32 * sit + 44 * air - walk * sin(phase) * 26);
    final hip = body(near ? -12 : 14, -40);
    final ankle = Offset(x - 3 * cos(turn), y - 9 - 3 * sin(turn));

    if (near) {
      final spin = _rad(-8 - sit * 24 + pet[Joint.lean] * 0.5);
      void thigh(Offset by, Color color) => _group(() {
        _canvas
          ..translate(hip.dx + by.dx, hip.dy + by.dy)
          ..rotate(spin);
        _fill(_haunch, color);
      });
      thigh(const Offset(3, -1.5), _second);
      if (walk + air + sit >= 0.06) _paintShin(hip, ankle, _skin);
      thigh(const Offset(-1, 4.5), _skin);
    } else if (walk + air + sit >= 0.06) {
      _paintShin(hip, ankle, _third);
    }
    _group(() {
      _canvas
        ..translate(x, y - 7)
        ..rotate(turn);
      if (near) _fill(_fold, _second);
      _fill(_footPath, near ? _skin : _third);
      _line(_toes, near ? _second : world.petDarkest, 2.6);
    });
  }

  void _paintShin(Offset hip, Offset ankle, Color color) {
    final near = (60 - (ankle - hip).distance).clamp(0, 40) * 0.5;
    final knee = (hip + ankle) / 2 - Offset(near, 0);
    _fill(tube(hip, knee, ankle, _taper(18, 8), 7), color);
  }

  /// All there is past [at], looking in [direction].
  Path _beyond(Offset at, double direction) {
    final out = Offset.fromDirection(direction, 200);
    final side = Offset(-out.dy, out.dx);
    return Path()..addPolygon([
      at + side,
      at + side + out,
      at - side + out,
      at - side,
    ], true);
  }

  ({Path arm, Path fore, Path under, Path fingers, Path knuckles}) _arm(
    Offset shoulder,
    Offset hand, {
    required double bend,
    required double open,
    double point = 0,
    bool far = false,
  }) {
    final reach = hand - shoulder;
    final d = max(1.0, reach.distance);
    final out = (sqrt(max(0, 84 * 84 - d * d)) * 0.5 + 5) * bend;
    final elbow = (shoulder + hand) / 2 + Offset(-reach.dy, reach.dx) / d * out;
    final middle = (shoulder + elbow * 2 + hand) / 4;
    final a = (hand - elbow).direction;
    final w = (0.34 + 0.24 * open) * (open < 0.4 ? 1.25 : 1);
    final l = 7.5 + 10 * open;
    final fingers = Path(), knuckles = Path();
    void stroke(Path path, double from, double to, double r0, double r1) {
      final p = hand + Offset.fromDirection(a + from, r0);
      final q = hand + Offset.fromDirection(a + to, r1);
      path
        ..moveTo(p.dx, p.dy)
        ..lineTo(q.dx, q.dy);
    }

    stroke(fingers, -w, -w, 5, l);
    stroke(fingers, 0, 0, 5, l + 2 + 11 * point);
    stroke(fingers, w, w, 5, l);
    stroke(fingers, -bend.sign * 1.35, -bend.sign * 1.35, 5, 9 + 5 * open);
    if (open < 0.4) {
      for (final q in [-0.5, 0.5]) {
        stroke(knuckles, q * w, q * w * 0.9, 7, l + 3);
      }
    }
    return (
      arm: tube(
        shoulder,
        elbow,
        hand,
        far
            ? _widths(const [7, 9.4, 9.2, 8.4, 9])
            : _widths(const [10.5, 11.2, 9.8, 8.6, 9.2]),
        10,
      ),
      // What is in front of his belly: from an elbow beside him on, or all of
      // an arm whose elbow is before him.
      fore: _beyond(
        middle.dx < 58 ? shoulder - reach / d * 20 : middle - reach / d * 0.5,
        // Aslant, so that his side runs into the fold of his elbow.
        reach.direction - 0.42,
      ),
      // Its shade grows towards the hand, below it whichever way it bends.
      under: tube(
        shoulder + const Offset(1, 2),
        elbow + const Offset(-4, 7),
        hand + const Offset(-2, 5.5),
        _widths(const [7, 8.6, 8.4, 7.8, 7.6]),
        10,
      ),
      fingers: fingers,
      knuckles: knuckles,
    );
  }

  Offset _turned(Offset p, Offset around, double degrees) {
    final d = p - around;
    return around +
        Offset.fromDirection(d.direction + _rad(degrees), d.distance);
  }

  void _turnHead(double sx) => _canvas
    ..translate(0, -140)
    ..rotate(_rad(pet[Joint.head]))
    ..scale(1 / sx * min(sx, 1.06), 1)
    ..translate(0, 140);

  /// A point of his head, which goes [k] of the way with his snout.
  Offset _face(double x, double y, [double k = 1]) =>
      _turned(Offset(x, y), const Offset(10, -164), pet[Joint.sn] * k);

  /// Skull, snout and jaw in one line, so that nothing looks put on.
  Path _head() {
    final mo = max(pet[Joint.mo], pet[Joint.oh] * 0.42);
    return _through([
      _face(-37, -141, 0), _face(-47, -165, 0), _face(-42, -195, 0), //
      _face(-20, -215, 0), _face(8, -219, 0), _face(34, -207, 0.1),
      _face(53, -190, 0.5), _face(73, -179, 0.9), _face(91, -168.5),
      _face(99, -157), _face(92, -147), _face(74, -144.5, 0.96),
      _face(58 + 3 * mo, -139 + 15 * mo, 0.8),
      _face(42 + 5 * mo, -129 + 32 * mo, 0.5),
      _face(16, -122 + 27 * mo, 0.2), _face(-14, -125 + 8 * mo, 0),
    ]);
  }

  void _paintHead(double sx) {
    double j(Joint joint) => pet[joint];
    final mo = j(Joint.mo), sm = j(Joint.sm);
    _turnHead(sx);

    // Ears: two joints each, and they lag behind jumps.
    final lag = (pet.speed(Joint.y) / 14).clamp(-50, 50);
    final sway = pet.calm ? 0.0 : sin(pet.time * 1.3) * 2.2;
    (Offset, Offset, Offset) joints(
      Offset base,
      double up,
      double down1,
      double up1,
      double down2,
      double up2,
      double extra,
    ) {
      final a1 = _rad(_lerp(down1, up1, up) + extra * 0.4);
      final a2 = _rad(_lerp(down2, up2, up) + extra);
      final mid = base + Offset(sin(a1), -cos(a1)) * 54;
      return (base, mid, mid + Offset(sin(a2), -cos(a2)) * 54);
    }

    final n = joints(
      const Offset(-13, -196),
      j(Joint.eN),
      -60,
      -15,
      -168,
      -24,
      -lag + sway,
    );
    final f = joints(
      const Offset(21, -200),
      j(Joint.eF),
      48,
      10,
      158,
      20,
      lag - sway,
    );

    /// The hollow of an ear, from [from] to [to] of the way up.
    void hollow((Offset, Offset, Offset) e, double from, double to, Color c) {
      Offset on(double q) {
        final u = 1 - q;
        return e.$1 * (u * u) + e.$2 * (2 * u * q) + e.$3 * (q * q);
      }

      final a = on(from), b = on((from + to) / 2), z = on(to);
      _fill(tube(a, b * 2 - (a + z) / 2, z, _leaf(5, 11.5, 4), 8), c);
    }

    _fill(tube(f.$1, f.$2, f.$3, _leaf(13, 20.5, 7), 9), _third);
    hollow(f, 0.3, 0.84, world.petDarkest);

    final head = _head();
    _fill(head, _second);
    _group(() {
      _canvas.clipPath(head);
      _fill(head.shift(const Offset(3.5, -4)), _skin);
    });

    if (pet.outfit == Outfit.headband) {
      _group(() {
        _canvas.clipPath(head);
        for (final (width, color) in const [(8.5, _cloth), (2.2, _red)]) {
          _fill(
            tube(
              const Offset(-52, -186),
              const Offset(2, -232),
              const Offset(56, -203),
              (_) => width,
              12,
            ),
            color,
          );
        }
      });
    }

    _fill(tube(n.$1, n.$2, n.$3, _leaf(13, 20.5, 7), 9), _skin);
    hollow(n, 0.24, 0.86, _second);
    if (pet.outfit == Outfit.flower) _paintFlower(const Offset(-19, -207));

    // His mouth runs from under his snout to his cheek.
    final oh = j(Joint.oh), smirk = j(Joint.smirk);
    final front = _face(57 - 5 * smirk - 7 * mo, -145.5 + 3 * smirk, 0.8);
    final corner = _face(16 - 4 * smirk, -143 - 5 * sm - 6 * smirk, 0.1);
    if (oh > 0.12) {
      final at = _face(41, -138 + 7 * oh, 0.6);
      final round = Path()
        ..addOval(Rect.fromCenter(center: at, width: 15 * oh, height: 21 * oh));
      _fill(round, petInk);
      _group(() {
        _canvas.clipPath(round);
        _canvas.drawOval(
          Rect.fromCenter(
            center: at + Offset(0, 9 * oh),
            width: 14 * oh,
            height: 10 * oh,
          ),
          Paint()..color = _tongue,
        );
      });
    } else if (mo > 0.12) {
      final low = _face(47 - 3 * mo, -128 + 32 * mo, 0.6);
      final back = _face(16, -130 + 30 * mo, 0.2);
      final open = Path()
        ..moveTo(corner.dx, corner.dy)
        ..quadraticBezierTo(
          _lerp(corner.dx, front.dx, 0.5),
          _lerp(corner.dy, front.dy, 0.5) + 8,
          front.dx,
          front.dy,
        )
        ..cubicTo(
          low.dx + 6,
          low.dy,
          back.dx + 8,
          back.dy + 4,
          corner.dx,
          corner.dy,
        )
        ..close();
      _fill(open, petInk);
      final out = j(Joint.tongue);
      _group(() {
        _canvas.clipPath(open);
        _canvas.drawOval(
          Rect.fromCenter(
            // It goes down as the one over his lip comes out.
            center: _face(33, -131 + 25 * mo + 16 * out, 0.5),
            width: 34,
            height: 22 + 10 * mo,
          ),
          Paint()..color = _tongue,
        );
      });
      if (out > 0.05) {
        // Over his lower lip, and never above the upper one.
        final lip =
            corner * 0.125 +
            (back + const Offset(8, 4)) * 0.375 +
            (low + const Offset(6, 0)) * 0.375 +
            front * 0.125;
        _group(() {
          _canvas.clipPath(
            Path()
              ..moveTo(corner.dx, corner.dy)
              ..quadraticBezierTo(
                _lerp(corner.dx, front.dx, 0.5),
                _lerp(corner.dy, front.dy, 0.5) + 8,
                front.dx,
                front.dy,
              )
              ..relativeLineTo(0, 80)
              ..relativeLineTo(-80, 0),
          );
          _canvas.drawRRect(
            RRect.fromLTRBR(
              lip.dx - 8.5,
              lip.dy - 13,
              lip.dx + 8.5,
              lip.dy + 10 * out,
              const Radius.circular(8.5),
            ),
            Paint()..color = _tongue,
          );
          _line(
            Path()
              ..moveTo(lip.dx, lip.dy - 5.5)
              ..lineTo(lip.dx, lip.dy + 2.5 * out),
            _tongueFold,
            1.6,
          );
        });
      }
    } else {
      final mid = _face(37 + 3 * smirk, -139 + 11 * sm, 0.45);
      _fill(
        tube(corner, mid, front, _widths(const [1.8, 2.5, 2.5, 1.7]), 10),
        petInk,
      );
    }
    if (smirk > 0.05 && oh <= 0.12) {
      // The cheek folds where his mouth goes up.
      _fill(
        tube(
          corner + const Offset(1.5, -6) * smirk,
          corner + const Offset(-3.5, -1) * smirk,
          corner + const Offset(-0.5, 5) * smirk,
          _widths([0.9, 2 * smirk, 0.9]),
        ),
        petInk,
      );
    }

    _group(() {
      final tip = _face(95, -158);
      _canvas
        ..translate(tip.dx, tip.dy)
        ..rotate(_rad(j(Joint.sn) * 0.6));
      _fill(_nose, petInk);
      _line(_glint, const Color(0xFFFFFFF4), 3.4);
    });

    _paintEye(const Offset(37, -188), const Size(25, 30), near: false);
    _paintEye(const Offset(8, -184), const Size(33, 37), near: true);
    if (pet.outfit == Outfit.glasses) _paintGlasses();
  }

  static const _cloth = Color(0xFFFFFDF6);
  static const _red = Color(0xFFE5484D), _darkRed = Color(0xFFB4323C);
  static const _blue = Color(0xFF2585C9), _darkBlue = Color(0xFF17618F);

  /// What he wears around his neck, under his chin.
  void _paintCollar() {
    switch (pet.outfit) {
      case Outfit.scarf:
        final end = tube(
          const Offset(30, -112),
          const Offset(48, -92),
          const Offset(41, -62),
          _taper(8, 11),
        );
        _fill(end.shift(const Offset(-3, 2)), _darkRed);
        _fill(end, _red);
        _group(() {
          _canvas.clipPath(end);
          for (final y in const [-72.0, -62.0]) {
            _line(
              Path()
                ..moveTo(24, y - 2)
                ..lineTo(60, y + 2),
              _cloth,
              4,
            );
          }
        });
        Path round(double down, double width) => tube(
          Offset(-50, -128 + down),
          Offset(2, -92 + down),
          Offset(55, -126 + down),
          (_) => width,
          12,
        );
        _fill(round(4, 12), _darkRed);
        _fill(round(0, 12), _red);
      case Outfit.bowtie:
        _group(() {
          _canvas
            ..translate(27, -107)
            ..rotate(-0.12);
          _fill(_bow, _blue);
          _canvas.drawRRect(
            RRect.fromLTRBR(-6, -7, 6, 7, const Radius.circular(4)),
            Paint()..color = _darkBlue,
          );
        });
      case _:
    }
  }

  static final _bow = svgPath(
    'M0-3C8-12 18-17 25-14C29-12 29 12 25 14C18 17 8 12 0 3'
    'C-8 12-18 17-25 14C-29 12-29-12-25-14C-18-17-8-12 0-3Z',
  );

  void _paintGlasses() {
    void ring(Offset at, double w, double h) {
      final round = Path()
        ..addOval(Rect.fromCenter(center: at, width: w, height: h));
      _fill(round, const Color(0x2EFFFFFF));
      _line(round, petInk, 4);
    }

    _line(svgPath('M-13-187L-40-193M27-187'), petInk, 4);
    ring(const Offset(39.5, -187.5), 27, 36);
    ring(const Offset(7, -183.5), 40, 43);
  }

  void _paintFlower(Offset at) {
    for (var i = 0; i < 5; i++) {
      _canvas.drawCircle(
        at + Offset.fromDirection(-pi / 2 + i * 2 * pi / 5, 9),
        7.2,
        Paint()..color = _cloth,
      );
    }
    _canvas.drawCircle(at, 5.4, Paint()..color = const Color(0xFFE3A52C));
  }

  static const _tongue = Color(0xFFFF8A8A);
  static const _tongueFold = Color(0xFFD95F6A);
  static final _nose = svgPath(
    'M-10-5C-7-12 4-14 11-10.500C17-7.500 18 1 13 6C8 11-2 11-7 7'
    'C-11 4-12-1-10-5Z',
  );
  static final _glint = svgPath('M0-6.200Q3.500-8 7-6.600');

  void _paintEye(Offset at, Size size, {required bool near}) {
    double j(Joint joint) => pet[joint];
    final lid = pet.blinking ? 0.02 : j(Joint.lid).clamp(0.0, 1.0);
    final w = size.width / 2, h = size.height / 2;
    final ball = Path()
      ..addOval(
        Rect.fromCenter(center: Offset.zero, width: w * 2, height: h * 2),
      );
    const white = Color(0xFFFFFFF4);
    _canvas.save();
    _canvas.translate(at.dx, at.dy);
    final joy = max(j(Joint.joy), near ? j(Joint.wink) : 0.0);
    final shut = joy > 0.6;
    if (!shut) _fill(ball, white);
    _group(() {
      if (shut) return;
      _canvas.clipPath(ball);
      final pupil = Offset(j(Joint.px) * w * 0.4, j(Joint.py) * h * 0.38);
      final k = 1 + j(Joint.pupil) * 0.6;
      _canvas
        ..drawOval(
          Rect.fromCenter(
            center: pupil,
            width: w * 1.3 * k,
            height: h * 1.34 * k,
          ),
          Paint()..color = petInk,
        )
        ..drawCircle(
          pupil + Offset(w * 0.26, -h * 0.2) * k,
          w * 0.24 * k,
          Paint()..color = white,
        )
        ..drawCircle(
          pupil + Offset(-w * 0.2, h * 0.32) * k,
          w * 0.1 * k,
          Paint()..color = white,
        );
    });
    if (shut) {
      // Shut by his cheek: the lash arches.
      _fill(
        tube(
          Offset(-w * 0.9, h * 0.34),
          Offset(0, -h * 0.72),
          Offset(w * 0.9, h * 0.34),
          _widths(const [1.5, 2.8, 1.5]),
        ),
        petInk,
      );
    } else if (lid < 0.16) {
      // Shut: the lid is all there is, with the lash along its foot.
      _fill(ball, _second);
      _fill(
        tube(
          Offset(-w * 0.86, h * 0.1),
          Offset(0, h * 0.78),
          Offset(w * 0.86, h * 0.1),
          _widths(const [1.3, 2.4, 1.3]),
        ),
        petInk,
      );
    } else if (lid < 0.97) {
      _group(() {
        final tilt = near ? j(Joint.lt) : -j(Joint.lt);
        _canvas.rotate(_rad(tilt - (j(Joint.lean) + j(Joint.head)) * 0.8));
        final y = -h + 2 * h * (1 - lid);
        final x = w * sqrt(max(0.0, 1 - y * y / (h * h)));
        _group(() {
          _canvas.clipPath(ball);
          _fill(
            Path()
              ..moveTo(-40, -60)
              ..lineTo(-40, y)
              ..lineTo(-x, y)
              ..quadraticBezierTo(0, y - 4, x, y)
              ..lineTo(40, y)
              ..lineTo(40, -60)
              ..close(),
            _second,
          );
        });
        _fill(
          tube(
            Offset(-x - 0.5, y),
            Offset(0, y - 4),
            Offset(x + 0.8, y),
            _widths(const [1.1, 2, 2.2, 1.5]),
          ),
          petInk,
        );
      });
    }
    final low = max(j(Joint.low), joy * 1.4);
    if (low > 0.02 && !shut) {
      // The cheek comes up when he smiles with his eyes.
      _group(() {
        _canvas.clipPath(ball);
        _canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, h * (2.05 - low * 0.95)),
            width: w * 3.2,
            height: h * 2,
          ),
          Paint()..color = _skin,
        );
      });
    }
    final brow = j(Joint.brow);
    if (brow > 0.05) {
      // The far one is at the edge of his head.
      final y = -h - (near ? 2 + 6 * brow : 0.5 + 2.5 * brow);
      _fill(
        tube(
          Offset(-w * 0.62, y + (near ? 2.5 : 0.5)),
          Offset(0, y - 4),
          Offset(w * 0.62, y + (near ? 0.5 : 2.5)),
          _widths([1.2 * min(1, brow * 2), 2.3 * min(1, brow * 2), 1]),
        ),
        petInk,
      );
    }
    _canvas.restore();
  }

  @override
  bool shouldRepaint(PetPainter old) =>
      old.pet != pet || old.world != world || old.mirror != mirror;
}
