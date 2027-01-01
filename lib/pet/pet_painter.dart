import 'dart:math';
import 'package:flutter/material.dart';
import '../art/drawing.dart';
import '../services/pet_service.dart';
import '../utils/world.dart';
import 'pet.dart';

double _lerp(double a, double b, double t) => a + (b - a) * t;
double _rad(double degrees) => degrees * pi / 180;

/// A soft limb along a curve, where [width] gives half its width. Ears, snout,
/// arms and tail are all this shape.
Path _tube(
  Offset a,
  Offset b,
  Offset c,
  double Function(double t) width, [
  int n = 9,
]) {
  final left = <Offset>[], right = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final t = i / n, u = 1 - t, h = width(t);
    final p = a * (u * u) + b * (2 * u * t) + c * (t * t);
    var d = (b - a) * u + (c - b) * t;
    d = d.distance == 0 ? d : d / d.distance;
    left.add(p + Offset(-d.dy, d.dx) * h);
    right.add(p + Offset(d.dy, -d.dx) * h);
  }
  final path = Path()..moveTo(left.first.dx, left.first.dy);
  void along(List<Offset> q) {
    for (var i = 1; i < n; i++) {
      final to = i == n - 1 ? q[n] : (q[i] + q[i + 1]) / 2;
      path.quadraticBezierTo(q[i].dx, q[i].dy, to.dx, to.dy);
    }
  }

  along(left);
  path.arcToPoint(
    right.last,
    radius: Radius.circular(width(1) * (width(1) < width(0.8) ? 1.14 : 1)),
    clockwise: false,
  );
  along(right.reversed.toList());
  path
    ..arcToPoint(
      left.first,
      radius: Radius.circular(width(0)),
      clockwise: false,
    )
    ..close();
  return path;
}

double Function(double) _taper(double a, double b) =>
    (t) => _lerp(a, b, t);

final _footPath = svgPath(
  'M-11-3C-12-11-4-14 6-13C18-12 28-8 38-8C41-11 48-10 50-6C54-8 59-5 59-1'
  'C63 0 64 7 57 7H-1C-8 7-11 2-11-3Z',
);
final _toes = svgPath('M44-4Q47-1 45 3M53-3Q55 0 53 3');
final _torso = svgPath(
  'M-31-164C-33-122-63-98-64-50C-64-18-40-5 0-5C44-5 72-18 71-52'
  'C70-94 40-112 40-158Z',
);
final _shade = svgPath(
  'M-90-160C-34-150-54-96-50-54C-46-16-10-12 90-13V10H-90Z',
);
final _belly = svgPath('M96-98C48-112 4-92 2-50C1-18 26 2 60 2H100Z');
final _jaw = svgPath('M0-132C26-126 50-134 60-152L20-164Z');
final _skull = svgPath(
  'M-40-166C-41-193-22-211 5-211C31-211 46-195 47-173C48-149 33-132 6-130'
  'C-22-128-39-144-40-166Z',
);

/// Curled up: what breathes, then the rest, back to front.
final _curledIn = [
  (svgPath('M-86-2C-102-52-66-102-4-104C58-106 92-62 84-2Z'), 1),
  (svgPath('M-86-2C-97-38-82-74-48-92C-72-60-66-22-34-2Z'), 2),
  (svgPath('M-30-2C-50-32-26-62 6-58C34-54 44-26 30-2Z'), 2),
  (svgPath('M-22-2C-42-30-20-56 8-53C32-50 40-24 26-2Z'), 1),
];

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
    double swell(double t, double base, double by, double k, [double o = 0]) =>
        base + by * sin(pi * min(1, t * k + o));
    double ear(double t) =>
        7 + 12 * pow(sin(pi * min(1, t * 0.8 + 0.04)), 1.2).toDouble();

    _canvas.scale(1, pet[Joint.sq]);
    _group(() {
      _canvas.scale(2 - breath, breath);
      for (final (path, tone) in _curledIn) {
        _fill(path, tone == 1 ? _skin : _second);
      }
    });
    _fill(svgPath('M58-58C88-82 120-78 118-58C116-42 90-38 70-42Z'), _third);
    _fill(
      svgPath(
        'M30-38C28-66 50-80 74-76C100-72 112-54 130-30C140-16 136-4 122-3'
        'H70C46-3 32-16 30-38Z',
      ),
      _skin,
    );
    _fill(svgPath('M52-3C80-12 110-10 130-10C130-5 127-3 122-3Z'), _second);
    _fill(
      Path()..addOval(
        Rect.fromCenter(center: const Offset(131, -17), width: 19, height: 17),
      ),
      petInk,
    );
    _line(svgPath('M128-21L130-22'), const Color(0xFFFFFFF4), 3);
    _line(svgPath('M62-42Q72-34 84-41M92-44Q98-38 106-43'), petInk, 4.2);
    _line(svgPath('M84-16Q96-10 106-14'), petInk, 3.6);
    _fill(
      _tube(
        const Offset(54, -64),
        const Offset(6, -128),
        const Offset(-64, -98),
        ear,
      ).shift(const Offset(1, 5)),
      _second,
    );
    _fill(
      _tube(
        const Offset(54, -64),
        const Offset(6, -130),
        const Offset(-64, -102),
        ear,
      ),
      _skin,
    );
    _fill(
      _tube(
        const Offset(30, -84),
        const Offset(0, -113),
        const Offset(-48, -102),
        (t) => swell(t, 2, 6, 0.8, 0.1),
      ),
      _second,
    );
    _line(svgPath('M-78-14C-112-4-106 6-60 4C-10 2 50 6 78 1'), _second, 12);
    _fill(
      _tube(
        const Offset(74, 2),
        const Offset(86, 1),
        const Offset(100, 0),
        (t) => swell(t, 5, 7, 0.75, 0.1),
      ),
      _third,
    );
    _fill(
      _tube(
        const Offset(98, 0),
        const Offset(104, -1),
        const Offset(110, -2),
        (t) => 7.4 - 3 * t,
        5,
      ),
      world.petLight,
    );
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
      body(-10, -112),
      hands.near,
      bend: j(Joint.nb),
      open: j(Joint.no),
      point: j(Joint.ix),
    );
    final far = _arm(
      body(36, -112),
      hands.far,
      bend: j(Joint.fb),
      open: j(Joint.fo),
      far: true,
    );

    _paintLeg(body, near: false);
    inBody(() {
      _fill(_torso, _skin);
      _canvas.clipPath(_torso);
      _fill(_belly, world.petLight);
      _fill(_shade, _second);
    });
    _fill(far.arm, _second);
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
    _fill(near.arm.shift(const Offset(-2, 5)), _second);
    _fill(near.arm, _skin);
    _line(near.fingers, _skin, 9.5);
    _line(near.knuckles, _second, 2.6);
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
    final along = (end - bend) / (end - bend).distance;
    _fill(_tube(root, bend, end, _taper(7.5, 4.5), 12), _second);
    _fill(
      _tube(
        end - along * 6,
        end + along * 10,
        end + along * 28,
        (q) => 4 + 9 * sin(pi * (q * 0.75 + 0.1)),
      ),
      _third,
    );
    _fill(
      _tube(
        end + along * 25,
        end + along * 33,
        end + along * 40,
        (q) => 8.6 - 4.4 * q,
        6,
      ),
      world.petLight,
    );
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
      final spin = _rad(-16 - sit * 20 + pet[Joint.lean] * 0.5);
      void thigh(Offset by, Color color) => _group(() {
        _canvas
          ..translate(hip.dx, hip.dy)
          ..rotate(spin);
        _canvas.drawOval(
          Rect.fromCenter(center: by, width: 66, height: 58),
          Paint()..color = color,
        );
      });
      thigh(const Offset(5, -1), _second);
      if (walk + air + sit >= 0.06) _paintShin(hip, ankle, _skin);
      thigh(const Offset(0, 4), _skin);
    } else if (walk + air + sit >= 0.06) {
      _paintShin(hip, ankle, _third);
    }
    _group(() {
      _canvas
        ..translate(x, y - 7)
        ..rotate(turn);
      _fill(_footPath, near ? _skin : _third);
      _line(_toes, near ? _second : world.petDarkest, 2.6);
    });
  }

  void _paintShin(Offset hip, Offset ankle, Color color) {
    final near = (60 - (ankle - hip).distance).clamp(0, 40) * 0.5;
    final knee = (hip + ankle) / 2 - Offset(near, 0);
    _fill(_tube(hip, knee, ankle, _taper(18, 8), 7), color);
  }

  ({Path arm, Path fingers, Path knuckles}) _arm(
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
      arm: _tube(
        shoulder,
        elbow,
        hand,
        far
            ? (u) => _lerp(2, 9.6, min(1, u * 1.7))
            : (u) => 10 - 2.6 * sin(pi * u * 0.9) + 0.6 * u,
        8,
      ),
      fingers: fingers,
      knuckles: knuckles,
    );
  }

  void _paintHead(double sx) {
    double j(Joint joint) => pet[joint];
    final mo = j(Joint.mo), sm = j(Joint.sm), sn = j(Joint.sn);
    _canvas
      ..translate(0, -140)
      ..rotate(_rad(j(Joint.head)))
      ..scale(1 / sx * min(sx, 1.06), 1)
      ..translate(0, 140);

    // Ears: two joints each, and they lag behind jumps.
    final lag = (pet.speed(Joint.y) / 14).clamp(-50, 50);
    final sway = pet.calm ? 0.0 : sin(pet.time * 1.3) * 2.2;
    double ear(double q) =>
        5.5 + 14 * pow(sin(pi * (q * 0.88 + 0.05)), 1.1).toDouble();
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
    _fill(_tube(f.$1, f.$2, f.$3, ear, 12), _third);

    _group(() {
      _turnJaw(sn);
      _fill(_jaw, _skin);
      if (mo > 0.12) {
        _fill(
          Path()
            ..moveTo(14, -150)
            ..lineTo(54, -150)
            ..quadraticBezierTo(56, -146 + 30 * mo, 36, -142 + 32 * mo)
            ..quadraticBezierTo(14, -142 + 28 * mo, 14, -150)
            ..close(),
          petInk,
        );
      }
      if (mo > 0.35) {
        _fill(
          Path()
            ..moveTo(20, -146 + 24 * mo)
            ..quadraticBezierTo(34, -158 + 30 * mo, 50, -146 + 20 * mo)
            ..quadraticBezierTo(46, -143 + 31 * mo, 35, -143 + 31 * mo)
            ..quadraticBezierTo(24, -143 + 30 * mo, 20, -146 + 24 * mo)
            ..close(),
          const Color(0xFFFF8A8A),
        );
      }
    });
    _fill(_skull, _skin);
    if (mo <= 0.12) {
      _group(() {
        _turnJaw(sn);
        _line(
          Path()
            ..moveTo(18, -140)
            ..quadraticBezierTo(33, -139 + 12 * sm, 48, -142.5 - 4 * sm),
          petInk,
          4.2,
        );
      });
    }

    // Snout
    const base = Offset(10, -164);
    final dir = _rad(sn + 6);
    final tip = base + Offset.fromDirection(dir, 84);
    final mid = base + Offset.fromDirection(dir - 0.24, 84 * 0.57);
    _fill(_tube(base, mid, tip, (q) => 25.5 - 16.5 * pow(q, 0.9)), _skin);
    if (mo <= 0.3) {
      _fill(
        _tube(
          Offset.lerp(base, tip, 0.46)! + const Offset(0, 16.6),
          Offset.lerp(base, tip, 0.72)! + const Offset(0, 11.5),
          tip + const Offset(-3, 6.5),
          _taper(1, 2.8),
          6,
        ),
        _second,
      );
    }
    _fill(_nose.shift(tip), petInk);
    _line(_glint.shift(tip), const Color(0xFFFFFFF4), 3);

    _paintEye(const Offset(33, -187), 12.5, near: false);
    _paintEye(const Offset(7, -184), 15, near: true);

    _fill(_tube(n.$1, n.$2, n.$3, ear, 12), _skin);
    Offset on(double q) {
      final u = 1 - q;
      return n.$1 * (u * u) + n.$2 * (2 * u * q) + n.$3 * (q * q);
    }

    final a = on(0.3), b = on(0.6), c = on(0.9);
    _fill(
      _tube(
        a,
        b * 2 - (a + c) / 2,
        c,
        (q) => 2.5 + 6.5 * sin(pi * (q * 0.84 + 0.08)),
      ),
      _second,
    );
  }

  static final _nose = svgPath(
    'M-8-6C-4-14 13-12 14-1C14 7 4 10-2 7C-8 4-10-1-8-6Z',
  );
  static final _glint = svgPath('M1-6L4.5-6.6');

  void _turnJaw(double snout) => _canvas
    ..translate(10, -164)
    ..rotate(_rad(snout * 0.62))
    ..translate(-10, 164);

  void _paintEye(Offset at, double r, {required bool near}) {
    double j(Joint joint) => pet[joint];
    final lid = pet.blinking ? 0.02 : j(Joint.lid).clamp(0.0, 1.0);
    final ball = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    _canvas.save();
    _canvas.translate(at.dx, at.dy);
    _fill(ball, const Color(0xFFFFFFF4));
    _group(() {
      _canvas.clipPath(ball);
      final pupil = Offset(j(Joint.px), j(Joint.py)) * r * 0.42;
      _canvas
        ..drawCircle(pupil, r * 0.6, Paint()..color = petInk)
        ..drawCircle(
          pupil + Offset(r * 0.22, -r * 0.2),
          r * 0.19,
          Paint()..color = const Color(0xFFFFFFF4),
        );
      _group(() {
        final tilt = near ? j(Joint.lt) : -j(Joint.lt);
        _canvas
          ..rotate(_rad(tilt - (j(Joint.lean) + j(Joint.head)) * 0.8))
          ..translate(
            0,
            -r +
                2 * r * (1 - lid) -
                (lid > 0.97 ? 4 : 0) +
                (lid < 0.16 ? 9 : 0),
          )
          ..drawRect(
            const Rect.fromLTWH(-26, -60, 52, 60),
            Paint()..color = _second,
          )
          ..drawRect(
            const Rect.fromLTWH(-26, -2.6, 52, 3.2),
            Paint()..color = petInk,
          );
      });
      _canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-26, r - j(Joint.low) * r * 0.95 + 0.5, 52, 40),
          const Radius.circular(18),
        ),
        Paint()..color = _skin,
      );
    });
    if (lid < 0.16) {
      _line(
        Path()
          ..moveTo(-r * 0.72, r * 0.16)
          ..quadraticBezierTo(0, r * 0.72, r * 0.72, r * 0.16),
        petInk,
        4.2,
      );
    }
    _canvas.restore();
  }

  @override
  bool shouldRepaint(PetPainter old) =>
      old.pet != pet || old.world != world || old.mirror != mirror;
}
