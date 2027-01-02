import 'dart:math';
import 'package:flutter/rendering.dart';

/// A point in centimetres with y upwards and the floor at 0, so lifts are set
/// with real measurements. [sharp] makes a corner in a [blob].
class Pt {
  final double x, y;
  final bool sharp;

  const Pt(this.x, this.y, [this.sharp = false]);

  Pt operator +(Pt o) => Pt(x + o.x, y + o.y, sharp);
  Pt operator -(Pt o) => Pt(x - o.x, y - o.y);
  Pt operator *(double k) => Pt(x * k, y * k, sharp);
  Pt operator -() => Pt(-x, -y);

  double get length => max(sqrt(x * x + y * y), 1e-6);
  Pt get unit => this * (1 / length);
  Pt get corner => Pt(x, y, true);

  /// The same on the side of [s], 1 or -1.
  Pt flip(double s) => Pt(x * s, y, sharp);

  /// The front of a limb that points this way.
  Pt get front => Pt(-y, x);

  /// Turned clockwise by [degrees].
  Pt turned(double degrees) {
    final c = cos(degrees * rad), s = sin(degrees * rad);
    return Pt(x * c + y * s, y * c - x * s);
  }

  static Pt mix(Pt a, Pt b, double t) => a + (b - a) * t;

  /// On the canvas, where y goes down.
  Offset get at => Offset(x, -y);
}

const rad = pi / 180;

double lerp(double a, double b, double t) => a + (b - a) * t;
double clamp01(double v) => v.clamp(0.0, 1.0);

/// Slow at both ends.
double ease(double t) => 0.5 - cos(pi * clamp01(t)) / 2;

/// The way [degrees] points: 0 is up, 90 is forward.
Pt dir(double degrees) => Pt(sin(degrees * rad), cos(degrees * rad));

/// A value that goes through [stops], each a moment and what it is then.
double keys(double p, List<(double, double)> stops) {
  var i = 0;
  while (i < stops.length - 2 && p > stops[i + 1].$1) {
    i++;
  }
  final (a, x) = stops[i];
  final (b, y) = stops[i + 1];
  return lerp(x, y, clamp01((p - a) / (b - a)));
}

/// The joint of two bones from [a] to [c]. [side] is the way it points: 1 is
/// to the front of a hanging limb.
Pt joint(Pt a, Pt c, double l1, double l2, double side) {
  final v = c - a;
  final d = v.length.clamp((l1 - l2).abs() + 0.1, l1 + l2 - 0.01);
  final u = v.unit;
  final x = (l1 * l1 - l2 * l2 + d * d) / (2 * d);
  final h = sqrt(max(0, l1 * l1 - x * x));
  return a + u * x + u.front * (h * side);
}

/// A smooth closed shape through [points].
Path blob(List<Pt> points, [double k = 0.36]) {
  final q = [
    for (final (i, p) in points.indexed)
      if ((p - points[(i + 1) % points.length]).length > 0.05) p,
  ];
  final n = q.length;
  final ways = [
    for (final (i, p) in q.indexed)
      p.sharp ? const Pt(0, 0) : (q[(i + 1) % n] - q[(i - 1 + n) % n]).unit,
  ];
  final path = Path()..moveTo(q[0].x, -q[0].y);
  for (var i = 0; i < n; i++) {
    final a = q[i], b = q[(i + 1) % n];
    final l = (b - a).length * k;
    final c = (a + ways[i] * l).at, d = (b - ways[(i + 1) % n] * l).at;
    path.cubicTo(c.dx, c.dy, d.dx, d.dy, b.x, -b.y);
  }
  return path..close();
}

Path poly(List<Pt> points) =>
    Path()..addPolygon([for (final p in points) p.at], true);

/// A round-ended bar of width [w].
Path bar(Pt a, Pt b, double w) {
  final n = (b - a).unit.front * (w / 2);
  final r = Radius.circular(w / 2);
  final to = (b + n).at,
      over = (b - n).at,
      back = (a - n).at,
      from = (a + n).at;
  return Path()
    ..moveTo(from.dx, from.dy)
    ..lineTo(to.dx, to.dy)
    ..arcToPoint(over, radius: r)
    ..lineTo(back.dx, back.dy)
    ..arcToPoint(from, radius: r)
    ..close();
}

Path disc(Pt c, double rx, [double? ry]) => Path()
  ..addOval(
    Rect.fromCenter(center: c.at, width: rx * 2, height: (ry ?? rx) * 2),
  );

/// A box that stands on [y].
Path box(double x, double y, double w, double h, [double r = 2]) =>
    Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, -(y + h), w, h),
        Radius.circular(min(r, min(w, h) / 2)),
      ),
    );

/// Widths along a bone: where on it, then the centimetres to the front and to
/// the back.
typedef Widths = List<(double, double, double)>;

double _side((double, double, double) row, bool front) =>
    front ? row.$2 : row.$3;

/// [table] at [t], smooth between its rows.
double widthAt(Widths table, double t, {bool front = true}) {
  var i = 0;
  while (i < table.length - 2 && t > table[i + 1].$1) {
    i++;
  }
  double slope(int k) {
    final a = table[max(0, k - 1)], b = table[min(table.length - 1, k + 1)];
    return (_side(b, front) - _side(a, front)) / (b.$1 - a.$1);
  }

  final a = table[i], b = table[i + 1];
  final h = b.$1 - a.$1;
  final u = clamp01((t - a.$1) / h);
  final v = u * u, w = v * u;
  return (2 * w - 3 * v + 1) * _side(a, front) +
      (w - 2 * v + u) * h * slope(i) +
      (3 * v - 2 * w) * _side(b, front) +
      (w - v) * h * slope(i + 1);
}

/// Where two lines of points first meet.
({int i, int j, double t, double u, Pt at})? _cross(List<Pt> a, List<Pt> b) {
  for (var i = a.length - 1; i > 0; i--) {
    for (var j = 0; j < b.length - 1; j++) {
      final p = a[i - 1], r = a[i] - p;
      final q = b[j], s = b[j + 1] - q;
      final c = r.x * s.y - r.y * s.x;
      if (c.abs() < 1e-9) continue;
      final d = q - p;
      final t = (d.x * s.y - d.y * s.x) / c;
      final u = (d.x * r.y - d.y * r.x) / c;
      if (t >= 0 && t <= 1 && u >= 0 && u <= 1) {
        return (i: i, j: j, t: t, u: u, at: p + r * t);
      }
    }
  }
  return null;
}

/// One skin over two bones: round on the outside of the bend, a real crease on
/// the inside.
class Limb {
  final Pt a, b, c;
  final Widths upper, lower;
  final double k;

  /// How far the front of the upper bone swells.
  final double bulge;

  final Pt _d1, _d2, _n1, _n2;
  final double _l1, _l2;

  /// How far each side can be used before the crease, on both bones.
  (double, double) _front = (1, 0), _back = (1, 0);

  late final List<Pt> front, back;

  Limb(this.a, this.b, this.c, this.upper, this.lower, this.k, [this.bulge = 0])
    : _d1 = (b - a).unit,
      _d2 = (c - b).unit,
      _n1 = (b - a).unit.front,
      _n2 = (c - b).unit.front,
      _l1 = (b - a).length,
      _l2 = (c - b).length {
    front = _edge(1);
    back = _edge(-1);
  }

  Pt get n1 => _n1;
  double get bend => _d2.x * _n1.x + _d2.y * _n1.y;

  double _w1(double t, double v) =>
      widthAt(upper, t, front: v > 0) * k +
      (v > 0 ? bulge * max(0, sin(pi * clamp01((t - 0.25) / 0.65))) : 0);
  double _w2(double t, double v) => widthAt(lower, t, front: v > 0) * k;

  /// A point of the upper bone: [t] along it and [v] across, 1 is its front.
  Pt onUpper(double t, double v, [bool sharp = false]) {
    final p = a + _d1 * (_l1 * t) + _n1 * (v * _w1(t, v));
    return Pt(p.x, p.y, sharp);
  }

  Pt onLower(double t, double v, [bool sharp = false]) {
    final p = b + _d2 * (_l2 * t) + _n2 * (v * _w2(t, v));
    return Pt(p.x, p.y, sharp);
  }

  List<Pt> _edge(double s) {
    final up = [for (final r in upper) onUpper(r.$1, s)];
    final low = [for (final r in lower) onLower(r.$1, s)];
    if (bend * s > 0.02) {
      final x = _cross(up, low);
      if (x == null) return [...up.take(up.length - 1), ...low.skip(1)];
      final limit = (
        lerp(upper[x.i - 1].$1, upper[x.i].$1, x.t),
        lerp(lower[x.j].$1, lower[x.j + 1].$1, x.u),
      );
      s > 0 ? _front = limit : _back = limit;
      return [...up.take(x.i), x.at, ...low.skip(x.j + 1)];
    }
    final turn = acos((_n1.x * _n2.x + _n1.y * _n2.y).clamp(-1, 1)) / rad;
    final count = (turn / 40).ceil();
    final way = _n1.x * _n2.y - _n1.y * _n2.x < 0 ? -1 : 1;
    final r1 = _w1(1, s), r2 = _w2(0, s);
    return [
      ...up,
      for (var i = 1; i < count; i++)
        b +
            (_n1 * s).turned(-way * turn * i / count) *
                (lerp(r1, r2, i / count) * (1 + 0.05 * sin(pi * i / count))),
      ...low.skip(1),
    ];
  }

  double _keep(double t, double v, bool low) {
    final limit = v < 0 ? _back : _front;
    return low
        ? max(t, limit.$2 * v.abs())
        : min(t, 1 - (1 - limit.$1) * v.abs());
  }

  Path get skin => blob(outline);
  List<Pt> get outline => [...front, ...back.skip(1).toList().reversed];

  /// The dark side, up to [v] across and from [from] along the upper bone.
  Path shade(double v, [double from = 0]) {
    final gap = 0.06 + 0.22 * min(1, bend.abs());
    List<Pt> line(bool low) => [
      for (var i = 0; i < 5; i++)
        () {
          final t = lerp(low ? gap : max(0.06, from), low ? 1 : 1 - gap, i / 4);
          final w = v * (1 - 0.25 * sin(pi * t));
          return low
              ? onLower(_keep(t, v, true), w)
              : onUpper(_keep(t, v, false), w);
        }(),
    ];
    return blob([
      ...back.skip(from > 0 ? 2 : 1),
      ...line(true).reversed,
      ...line(false).reversed,
    ]);
  }

  /// The lower half again, for when it folds in front of the upper.
  Path get over => blob([
    for (final r in lower.skip(1)) onLower(r.$1, 1),
    for (final r in lower.skip(1).toList().reversed) onLower(r.$1, -1),
  ]);
  Path overShade(double v) => blob([
    for (final t in const [0.1, 0.26, 0.45, 0.65, 0.85, 1.0]) onLower(t, v),
    for (final t in const [1.0, 0.85, 0.65, 0.45, 0.26, 0.1])
      onLower(t, v * 0.35),
  ]);

  /// A muscle of the upper or lower bone, kept out of the crease.
  Path muscleUp(List<Pt> q) =>
      blob([for (final p in q) onUpper(_keep(p.x, p.y, false), p.y, p.sharp)]);
  Path muscleLow(List<Pt> q) =>
      blob([for (final p in q) onLower(_keep(p.x, p.y, true), p.y, p.sharp)]);
}
