import 'dart:math';
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../../art/drawing.dart';
import '../../pet/pet_painter.dart' show tube;
import '../../services/pet_service.dart' show Den;
import '../../utils/world.dart';

/// The size of the scene all numbers here belong to. In Arabic it is mirrored.
const burrowSize = Size(390, 844);

/// A room of his home: where it is and where he stands in it.
enum Room {
  outside(World.calm, Rect.fromLTWH(20, 116, 350, 150), 128),
  books(World.calm, Rect.fromLTWH(14, 290, 166, 134), 118),
  gym(World.move, Rect.fromLTWH(210, 278, 166, 146), 300),
  water(World.water, Rect.fromLTWH(14, 444, 132, 156), 82),
  kitchen(World.food, Rect.fromLTWH(178, 444, 198, 138), 230),
  sleep(World.wine, Rect.fromLTWH(14, 620, 206, 122), 92),

  /// He never goes here.
  worship(World.calm, Rect.fromLTWH(256, 602, 120, 140), 316);

  const Room(this.world, this.box, this.stand);
  final World world;
  final Rect box;
  final double stand;

  double get floor => this == outside ? 258 : box.bottom - 16;

  /// Where his feet are. In bed they are a little higher.
  double get feet => floor + (this == sleep ? -12 : 4);
}

/// The tunnel that joins the rooms.
const _shaft = [
  Offset(195, 256), Offset(195, 424), Offset(162, 486), //
  Offset(162, 590), Offset(238, 644), Offset(238, 712),
];

double _shaftX(double y) {
  final i = _shaft.indexWhere((p) => p.dy >= y).clamp(1, _shaft.length - 1);
  final a = _shaft[i - 1], b = _shaft[i];
  return lerpDouble(a.dx, b.dx, ((y - a.dy) / (b.dy - a.dy)).clamp(0, 1))!;
}

/// The way through the tunnel from one room to another.
List<Offset> tunnel(Room from, Room to) {
  final a = from.floor - 2, b = to.floor - 2, down = b > a;
  return [
    Offset(from.stand, a),
    Offset(_shaftX(a), a),
    for (final p in down ? _shaft : _shaft.reversed)
      if (down ? p.dy > a + 6 && p.dy < b - 6 : p.dy < a - 6 && p.dy > b + 6) p,
    Offset(_shaftX(b), b),
    Offset(to.stand, b),
  ];
}

/// What the rooms hold.
class Belongings {
  /// Days with a walk, with reading, with training, and with anything done.
  final int stones, books, visits, days;

  /// The drawings of today's last foods.
  final List<String> foods;

  /// Null without a habit of prayer, which leaves the room out.
  final bool? lamp;

  const Belongings({
    this.stones = 0,
    this.books = 0,
    this.visits = 0,
    this.days = 0,
    this.foods = const [],
    this.lamp,
  });

  int of(Room room) => switch (room) {
    Room.outside => stones,
    Room.books => books,
    Room.gym => visits,
    _ => foods.length,
  };
}

const _wood = Color(0xFF9A5833), _darkWood = Color(0xFF6F3A1E);

/// The earth around the rooms, the tunnel in it and the stones.
({Color earth, Color hole, Color stone}) denColors(Den den) => switch (den) {
  Den.clay => (
    earth: const Color(0xFF4C0D2A),
    hole: const Color(0xFF2C0517),
    stone: World.wine.deep,
  ),
  Den.reeds => (
    earth: const Color(0xFF123F3A),
    hole: const Color(0xFF08231F),
    stone: const Color(0xFF0C302C),
  ),
  Den.tiles => (
    earth: const Color(0xFF17305E),
    hole: const Color(0xFF0B1936),
    stone: const Color(0xFF10234A),
  ),
  Den.stars => (
    earth: const Color(0xFF3A2160),
    hole: const Color(0xFF1D0E34),
    stone: const Color(0xFF2C174C),
  ),
};
const _night = Color(0xFFFBE6B0), _paper = Color(0xFFFFFDF6);
const _spines = [
  Color(0xFFDB6A94), Color(0xFF2585C9), Color(0xFFDE6429), //
  Color(0xFF8FBE0C), Color(0xFF4C0D2A), Color(0xFFE3A52C),
];

void _mirrored(Canvas canvas, bool mirror) {
  if (!mirror) return;
  canvas
    ..translate(burrowSize.width, 0)
    ..scale(-1, 1);
}

/// The dune, the tunnel and the rooms with what is in them.
class BurrowPainter extends CustomPainter {
  final Belongings has;

  /// The room that is open, and how far the others have faded.
  final Room? open;
  final double faded;

  /// The newest thing in this room is still falling, from 0 to 1.
  final Room? fresh;
  final Animation<double> fall;
  final bool mirror;
  final Den den;

  BurrowPainter(
    this.has, {
    required this.open,
    required this.faded,
    required this.fresh,
    required this.fall,
    required this.mirror,
    this.den = Den.clay,
  }) : super(repaint: fall);

  late Canvas _canvas;

  void _fill(Path path, Color color) =>
      _canvas.drawPath(path, Paint()..color = color);
  void _rect(
    double x,
    double y,
    double w,
    double h,
    Color color, [
    double r = 0,
  ]) => _canvas.drawRRect(
    RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(r)),
    Paint()..color = color,
  );
  void _line(Path path, Color color, double width) => _canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  /// An object that stands on [y], [size] wide.
  void _art(
    String name,
    World world,
    double x,
    double y,
    double size, {
    bool lit = true,
  }) {
    _canvas
      ..save()
      ..translate(x - size / 2, y - size * 112 / 120)
      ..scale(size / 120);
    Drawing.object(name).paint(_canvas, world, lit: lit);
    _canvas.restore();
  }

  /// Paints thing [i] of [n], which falls into place when it is new.
  void _thing(Room room, int i, int n, VoidCallback paint) {
    final falls = fresh == room && i == n - 1 && fall.value < 1;
    if (!falls) return paint();
    _canvas
      ..save()
      ..translate(0, -60 * (1 - Curves.bounceOut.transform(fall.value)));
    paint();
    _canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _canvas = canvas;
    _mirrored(canvas, mirror);
    const calm = World.calm;
    final (:earth, :hole, :stone) = denColors(den);
    _rect(-900, -900, 2190, 2600, calm.field);
    canvas.drawCircle(const Offset(92, 176), 46, Paint()..color = calm.light);
    _fill(
      svgPath(
        'M-900 226H-300C-120 206 20 236 120 222C200 212 300 206 390 226'
        'C470 244 560 220 690 214H1290V400H-900Z',
      ),
      calm.deep,
    );
    _palm();
    _fill(
      svgPath(
        'M-900 262H-300C-60 250 90 262 160 244C180 238 212 238 232 244'
        'C300 262 450 250 690 262H1290V1700H-900Z',
      ),
      earth,
    );
    for (final (x, y, rx) in const [
      (26.0, 436.0, 13.0), (368.0, 434.0, 15.0), (164.0, 610.0, 12.0), //
      (380.0, 592.0, 12.0), (238.0, 764.0, 18.0), (60.0, 770.0, 14.0),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: 14),
        Paint()..color = stone,
      );
    }
    final rooms = [
      for (final r in Room.values)
        if (r != Room.outside && (r != Room.worship || has.lamp != null)) r,
    ];
    final tunnels = Path()..addPolygon(_shaft, false);
    for (final r in rooms) {
      final y = r.floor - 14;
      tunnels
        ..moveTo(_shaftX(y), y)
        ..lineTo(r.box.left < 100 ? r.box.right - 14 : r.box.left + 14, y);
    }
    _line(tunnels, hole, 26);
    _fill(svgPath('M180 262V252A15 15 0 0 1 210 252V262Z'), hole);
    _stones();
    for (final r in rooms) {
      final far = open != null && open != Room.outside && open != r;
      final alpha = far ? 1 - 0.9 * faded : 1.0;
      if (alpha < 1) {
        canvas.saveLayer(
          r.box,
          Paint()..color = Color.fromRGBO(0, 0, 0, alpha),
        );
      } else {
        canvas.save();
      }
      canvas.clipRRect(
        RRect.fromRectAndRadius(r.box, const Radius.circular(34)),
      );
      final dark = r == Room.sleep;
      final b = r.box;
      _rect(
        b.left,
        b.top,
        b.width,
        b.height,
        dark ? r.world.deeper : r.world.field,
      );
      // The prayer room stays as it is.
      if (r != Room.worship) _wall(r, dark ? r.world.deep : r.world.light);
      _inside(r, behind: true);
      _rect(
        b.left,
        r.floor - 6,
        b.width,
        30,
        dark ? r.world.light : r.world.deep,
      );
      _inside(r, behind: false);
      canvas.restore();
    }
  }

  void _wall(Room room, Color color) {
    final Rect(:left, :top, :right) = room.box;
    final paint = Paint()..color = color.withValues(alpha: 0.6);
    final bottom = room.floor - 6;
    switch (den) {
      case Den.clay:
      case Den.reeds:
        for (var x = left + 6; x < right; x += 20) {
          _canvas.drawRect(Rect.fromLTRB(x, top, x + 9, bottom), paint);
        }
      case Den.tiles:
        final tiles = Path();
        for (var (y, row) = (bottom - 9, 0); y > bottom - 54; y -= 9, row++) {
          for (var x = left + (row.isOdd ? 9 : 0); x < right + 9; x += 18) {
            tiles.addPolygon([
              Offset(x, y - 7), Offset(x + 7, y), //
              Offset(x, y + 7), Offset(x - 7, y),
            ], true);
          }
        }
        _canvas.drawPath(tiles, paint);
      case Den.stars:
        for (var (y, row) = (top + 14, 0); y < bottom - 6; y += 19, row++) {
          for (var x = left + (row.isOdd ? 24 : 12); x < right; x += 24) {
            _canvas.drawCircle(Offset(x, y), row % 3 == 0 ? 3.4 : 2.2, paint);
          }
        }
    }
  }

  /// As old as the days on which something was done.
  void _palm() {
    const x = 306.0, y = 254.0;
    final h = 50 + min(100, has.days) * 0.62;
    final top = Offset(x + 14, y - h);
    final foot = const Offset(x, y + 6), bend = Offset(x - 4, y - h * 0.5);
    _fill(tube(foot, bend, top, (t) => 8 - 3 * t, 10), _wood);
    for (final t in const [0.2, 0.36, 0.52, 0.68, 0.84]) {
      final u = 1 - t;
      final p = foot * (u * u) + bend * (2 * u * t) + top * (t * t);
      _line(
        Path()
          ..moveTo(p.dx - 5, p.dy)
          ..quadraticBezierTo(p.dx, p.dy + 3, p.dx + 5, p.dy - 1),
        _darkWood,
        2.6,
      );
    }
    for (final (angle, length, color) in const [
      (-2.7, 52.0, Color(0xFF5B7D0A)), (-0.5, 52.0, Color(0xFF5B7D0A)), //
      (3.5, 50.0, Color(0xFF5B7D0A)), (-1.2, 34.0, Color(0xFF5B7D0A)),
      (-2.1, 44.0, Color(0xFF8FBE0C)), (-0.85, 48.0, Color(0xFF8FBE0C)),
      (3.05, 56.0, Color(0xFF8FBE0C)), (0.1, 54.0, Color(0xFF8FBE0C)),
    ]) {
      final d = Offset(cos(angle), sin(angle)) * length;
      _fill(
        tube(
          top,
          top + Offset(d.dx * 0.62, d.dy * 0.5 - 20),
          top + Offset(d.dx, d.dy + 12),
          (t) => 1.6 + 6 * sin(pi * (t * 0.86 + 0.06)),
          8,
        ),
        color,
      );
    }
    for (final d in const [Offset(-7, 9), Offset(1, 13), Offset(8, 8)]) {
      _canvas.drawCircle(top + d, 4, Paint()..color = _wood);
    }
  }

  void _stones() {
    final n = min(11, has.stones);
    for (var i = 0; i < n; i++) {
      final k = 3.5 + ((i * 5) % 3) * 0.9;
      _thing(Room.outside, i, n, () {
        _canvas.drawOval(
          Rect.fromCenter(
            center: Offset(24 + i * 15.5, 259 - k / 2),
            width: k * 2.7,
            height: k * 2,
          ),
          Paint()
            ..color = const [
              Color(0xFFDCBC74), Color(0xFFB9964F), _paper, //
              Color(0xFFDE6429),
            ][i % 4],
        );
      });
    }
  }

  /// What is in a room, [behind] its floor or on it.
  void _inside(Room room, {required bool behind}) {
    final floor = room.floor, world = room.world;
    switch (room) {
      case Room.books when behind:
        final n = min(14, has.books);
        _rect(24, 353, 82, 5, _wood, 2);
        _rect(24, 392, 82, 5, _wood, 2);
        for (var i = 0; i < n; i++) {
          final x = 28 + (i % 7) * 10.6, y = 353.0 + i ~/ 7 * 39;
          final h = 24.0 + (i * 7) % 9;
          _thing(room, i, n, () {
            _rect(x, y - h, 9.4, h, _spines[i % 6], 1.8);
            _rect(
              x + 2.4,
              y - h + 5,
              4.6,
              2.4,
              _paper.withValues(alpha: 0.7),
              1,
            );
          });
        }
        _art('lamp', world, 158, floor, 62);
      case Room.gym when behind:
        final marks = Path();
        for (var i = 0; i < min(30, has.visits); i++) {
          final x = 226.0 + i ~/ 5 * 27, k = i % 5;
          k == 4
              ? (marks
                  ..moveTo(x - 3, 325)
                  ..lineTo(x + 18, 313))
              : (marks
                  ..moveTo(x + k * 5, 310)
                  ..lineTo(x + k * 5, 328));
        }
        _line(marks, world.deeper, 2.4);
        _art('plates', world, 252, floor, 46);
      case Room.gym:
        _art('dumbbell', world, 240, floor + 8, 42);
      case Room.kitchen when behind:
        final top = floor - 42;
        _line(
          Path()
            ..moveTo(256, top + 4)
            ..lineTo(256, floor)
            ..moveTo(356, top + 4)
            ..lineTo(356, floor),
          _darkWood,
          6,
        );
        _rect(246, top, 120, 7, _darkWood, 3);
        final foods = has.foods, n = foods.length;
        for (final (i, art) in foods.indexed) {
          _thing(room, i, n, () {
            _art(
              art,
              world,
              280 + (i % 3) * (n > 2 ? 32.3 : 51),
              top - (i > 2 ? 40 : 0),
              52,
            );
          });
        }
      case Room.sleep when behind:
        _canvas
          ..drawCircle(const Offset(182, 654), 17, Paint()..color = _night)
          ..drawCircle(
            const Offset(189, 649),
            14,
            Paint()..color = world.deeper,
          );
        for (final p in const [
          Offset(146, 646),
          Offset(160, 672),
          Offset(124, 660),
        ]) {
          _canvas.drawCircle(p, 1.9, Paint()..color = _night);
        }
      case Room.sleep:
        _rect(22, floor - 14, 146, 17, _paper, 7);
        _rect(22, floor - 5, 146, 8, const Color(0xFFE6D9BF), 4);
        _rect(26, floor - 25, 40, 15, const Color(0xFFA9DEFF), 7);
        _canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            78,
            floor - 17,
            172,
            floor + 3,
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(10),
          ),
          Paint()..color = const Color(0xFF4FBBFF),
        );
        _rect(78, floor - 4, 94, 7, const Color(0xFF2585C9));
      case Room.worship when behind:
        final lit = has.lamp ?? false;
        _fill(
          svgPath('M282 ${floor}V670A34 34 0 0 1 350 670V${floor}Z'),
          lit ? world.light : world.deep,
        );
        _art('lantern', world, 316, 676, 40, lit: lit);
      case Room.worship:
        _art('stand', world, 316, floor + 4, 60);
      case _:
    }
  }

  @override
  bool shouldRepaint(BurrowPainter old) => true;
}

/// The water of the day, in front of him.
class PoolPainter extends CustomPainter {
  final double level;
  final double opacity;
  final Animation<double> wave;
  final bool mirror;

  PoolPainter(
    this.level,
    this.wave, {
    required this.opacity,
    required this.mirror,
  }) : super(repaint: wave);

  @override
  void paint(Canvas canvas, Size size) {
    _mirrored(canvas, mirror);
    final box = Room.water.box;
    canvas
      ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(34)))
      ..translate(
        wave.value * 40 - 40,
        box.bottom - 12 - level.clamp(0.04, 1) * 84,
      );
    final path = Path();
    for (var x = 0.0; x < 240; x += 40) {
      path
        ..quadraticBezierTo(x + 10, -5, x + 20, 0)
        ..quadraticBezierTo(x + 30, 5, x + 40, 0);
    }
    path
      ..lineTo(240, 200)
      ..lineTo(0, 200)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = World.water.deeper.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(PoolPainter old) =>
      old.level != level || old.opacity != opacity || old.mirror != mirror;
}
