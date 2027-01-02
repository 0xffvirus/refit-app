import 'package:flutter/material.dart';
import '../utils/world.dart';
import 'drawings.dart';

const _solid = <String, Color>{
  'P': Color(0xFFFFFDF6), 'P2': Color(0xFFE6D9BF), // paper
  'B': Color(0xFF4FBBFF), 'B2': Color(0xFF2585C9), // blue
  'B3': Color(0xFF1B5F94), 'Bl': Color(0xFFA9DEFF),
  'O': Color(0xFFFF8A4C), 'O2': Color(0xFFDE6429), // orange
  'O3': Color(0xFF9A4019), 'Ol': Color(0xFFFFC79F),
  'R': Color(0xFFFF9DBE), 'R2': Color(0xFFDB6A94), 'R3': Color(0xFF8E3157),
  'Y': Color(0xFFFFD25E), 'Y2': Color(0xFFE3A52C), // yellow
  'C': Color(0xFFFBE6B0), 'C2': Color(0xFFDCBC74), 'C3': Color(0xFFB9964F),
  'G': Color(0xFFCDFF00), 'G2': Color(0xFF8FBE0C), 'G3': Color(0xFF5B7D0A),
  'K': Color(0xFF2A1A14), // dark
  'W': Color(0xFF9A5833), 'W2': Color(0xFF6F3A1E), // wood
  'S': Color(0xFFCDD2C0), 'S2': Color(0xFF949B86), // steel
  'pk': petInk, 'pw': Color(0xFFFFFFF4),
};

/// His eyes, nose and mouth.
const petInk = Color(0xFF18200A);

class _Shape {
  final Path path;
  final String? fill;
  final String? stroke;
  final double width;
  final double opacity;

  /// Left out at small sizes, where it would only be noise.
  final bool fine;

  /// Part of a lamp that can be off.
  final bool lit;

  _Shape(
    this.path, {
    this.fill,
    this.stroke,
    this.width = 1,
    this.opacity = 1,
    this.fine = false,
    this.lit = false,
  });
}

/// One of the objects or icons in `drawings.dart`, read once and then painted
/// in the colours of any world.
///
/// shortcut: reads only the SVG that file uses, extend it when a new drawing
/// needs more.
class Drawing {
  final List<_Shape> _shapes;

  Drawing._(this._shapes);

  static final _objects = <String, Drawing>{};
  static final _icons = <String, Drawing>{};
  static final _glasses = <int, Drawing>{};
  static final head = Drawing._(_read(headDrawing, icon: false));

  static Drawing object(String key) => _objects.putIfAbsent(
    key,
    () => Drawing._(_read(objects[key]!, icon: false)),
  );

  static Drawing icon(String key) =>
      _icons.putIfAbsent(key, () => Drawing._(_read(icons[key]!, icon: true)));

  /// The glass, filled to [level] between 0 and 1.
  static Drawing glass(double level) {
    final step = (level.clamp(0, 1) * 100).round();
    return _glasses.putIfAbsent(step, () {
      final y = 104 - 0.74 * step;
      final l = 33.5 + (y - 26) * 0.083;
      final r = 120 - l;
      return Drawing._(
        _read(
          '<path class="oP" opacity=".66" d="M30 20H90L83.5 103Q82.5 112 74 112H46Q37.5 112 36.5 103Z"/>'
          '<path class="oB2" d="M$l ${y}H${r}L79 99Q78.5 105 72.5 105H47.5Q41.5 105 41 99Z"/>'
          '<path class="oB3" d="M72 ${y}H${r}L79 99Q78.5 105 72.5 105H62Q71 84 72 ${y}Z"/>'
          '<ellipse class="oBl" cx="60" cy="$y" rx="${60 - l}" ry="5"/>'
          '<path class="sP" d="M39.5 30L44 92" stroke-width="5" opacity=".75"/>',
          icon: false,
        ),
      );
    });
  }

  void paint(
    Canvas canvas,
    World world, {
    bool fine = true,
    bool lit = true,
    Color? ink,
    Color? hole,
  }) {
    Color color(String key) => switch (key) {
      'ink' => ink ?? world.ink,
      'hole' => hole ?? world.field,
      'p1' => world.pet,
      'p2' => world.petShade,
      'p3' => world.petDark,
      _ => _solid[key]!,
    };
    for (final s in _shapes) {
      if (s.fine && !fine) continue;
      if (s.fill case final key?) {
        final c = s.lit && !lit ? const Color(0xFF8A7A58) : color(key);
        canvas.drawPath(
          s.path,
          Paint()..color = c.withValues(alpha: c.a * s.opacity),
        );
      }
      if (s.stroke case final key?) {
        final c = color(key);
        canvas.drawPath(
          s.path,
          Paint()
            ..color = c.withValues(alpha: c.a * s.opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = s.width
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
  }
}

typedef _State = ({
  Matrix4 at,
  String? fill,
  String? stroke,
  double width,
  double opacity,
  bool fine,
});

final _tag = RegExp(r'<(/?)(\w+)([^>]*?)(/?)>');
final _attribute = RegExp(r'([\w-]+)="([^"]*)"');
final _number = RegExp(r'-?(?:\d+\.?\d*|\.\d+)');

List<_Shape> _read(String svg, {required bool icon}) {
  final shapes = <_Shape>[];
  final stack = <_State>[
    (
      at: Matrix4.identity(),
      fill: null,
      stroke: icon ? 'ink' : null,
      width: 3,
      opacity: 1,
      fine: false,
    ),
  ];
  for (final m in _tag.allMatches(svg)) {
    if (m[1] == '/') {
      stack.removeLast();
      continue;
    }
    final a = {for (final x in _attribute.allMatches(m[3]!)) x[1]!: x[2]!};
    double n(String key, [double other = 0]) =>
        a[key] == null ? other : double.parse(a[key]!);
    var (:at, :fill, :stroke, :width, :opacity, :fine) = stack.last;
    final classes = (a['class'] ?? '').split(' ');
    for (final c in classes) {
      if (c == 'kd') fine = true;
      if (c == 'k-f') (fill, stroke) = ('ink', null);
      if (c == 'k-h') (fill, stroke) = (null, 'hole');
      if (c.length > 1 && _solid.containsKey(c.substring(1))) {
        if (c[0] == 'o') fill = c.substring(1);
        if (c[0] == 's') stroke = c.substring(1);
      }
    }
    if (a['fill'] case final f? when f.startsWith('var(--')) {
      fill = f.substring(6, f.length - 1);
    }
    width = n('stroke-width', width);
    opacity *= n('opacity', 1);
    if (a['transform'] case final t?) at = at.multiplied(_transform(t));
    if (m[2] == 'g') {
      if (m[4] != '/') {
        stack.add((
          at: at,
          fill: fill,
          stroke: stroke,
          width: width,
          opacity: opacity,
          fine: fine,
        ));
      }
      continue;
    }
    var path = switch (m[2]) {
      'path' => svgPath(a['d']!),
      'circle' =>
        Path()..addOval(
          Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')),
        ),
      'ellipse' =>
        Path()..addOval(
          Rect.fromCenter(
            center: Offset(n('cx'), n('cy')),
            width: n('rx') * 2,
            height: n('ry') * 2,
          ),
        ),
      'rect' =>
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(n('x'), n('y'), n('width'), n('height')),
            Radius.circular(n('rx')),
          ),
        ),
      final other => throw FormatException('No way to draw <$other>'),
    };
    if (a['stroke-dasharray'] case final d?) path = _dashed(path, d);
    path = path.transform(at.storage);
    // Set last: a transformed path does not keep it.
    if (a['fill-rule'] == 'evenodd') path.fillType = PathFillType.evenOdd;
    shapes.add(
      _Shape(
        path,
        fill: fill,
        stroke: stroke,
        width: width,
        opacity: opacity,
        fine: fine,
        lit: classes.any((c) => c.startsWith('k-lit')),
      ),
    );
  }
  return shapes;
}

Path _dashed(Path path, String dashes) {
  final [on, off] = dashes.split(' ').map(double.parse).toList();
  final out = Path();
  for (final m in path.computeMetrics()) {
    for (var at = 0.0; at < m.length; at += on + off) {
      out.addPath(m.extractPath(at, at + on), Offset.zero);
    }
  }
  return out;
}

Matrix4 _transform(String text) {
  final m = Matrix4.identity();
  for (final f in RegExp(r'(\w+)\(([^)]*)\)').allMatches(text)) {
    final v = [for (final x in _number.allMatches(f[2]!)) double.parse(x[0]!)];
    switch (f[1]) {
      case 'translate':
        m.translateByDouble(v[0], v.length > 1 ? v[1] : 0, 0, 1);
      case 'scale':
        m.scaleByDouble(v[0], v.length > 1 ? v[1] : v[0], 1, 1);
      case 'rotate':
        final (x, y) = v.length > 2 ? (v[1], v[2]) : (0.0, 0.0);
        m
          ..translateByDouble(x, y, 0, 1)
          ..rotateZ(v[0] * 0.017453292519943295)
          ..translateByDouble(-x, -y, 0, 1);
    }
  }
  return m;
}

/// The `d` of an SVG path.
Path svgPath(String d) {
  final p = Path();
  final tokens = [
    for (final m in RegExp('[a-zA-Z]|${_number.pattern}').allMatches(d)) m[0]!,
  ];
  var i = 0;
  var command = '';
  var at = Offset.zero;
  var start = Offset.zero;
  Offset? cubic; // last control point, for S and T
  Offset? quad;
  double n() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[a-zA-Z]').hasMatch(tokens[i])) command = tokens[i++];
    final relative = command == command.toLowerCase();
    Offset point() => Offset(n(), n()) + (relative ? at : Offset.zero);
    Offset? nextCubic;
    Offset? nextQuad;
    switch (command.toUpperCase()) {
      case 'M':
        at = start = point();
        p.moveTo(at.dx, at.dy);
        command = relative ? 'l' : 'L';
      case 'L':
        at = point();
        p.lineTo(at.dx, at.dy);
      case 'H':
        at = Offset(n() + (relative ? at.dx : 0), at.dy);
        p.lineTo(at.dx, at.dy);
      case 'V':
        at = Offset(at.dx, n() + (relative ? at.dy : 0));
        p.lineTo(at.dx, at.dy);
      case 'C' || 'S':
        final a = command.toUpperCase() == 'C'
            ? point()
            : cubic == null
            ? at
            : at * 2 - cubic;
        final b = nextCubic = point();
        at = point();
        p.cubicTo(a.dx, a.dy, b.dx, b.dy, at.dx, at.dy);
      case 'Q' || 'T':
        final a = nextQuad = command.toUpperCase() == 'Q'
            ? point()
            : quad == null
            ? at
            : at * 2 - quad;
        at = point();
        p.quadraticBezierTo(a.dx, a.dy, at.dx, at.dy);
      case 'A':
        final radius = Radius.elliptical(n(), n());
        final turn = n();
        final large = n() == 1;
        final sweep = n() == 1;
        at = point();
        p.arcToPoint(
          at,
          radius: radius,
          rotation: turn,
          largeArc: large,
          clockwise: sweep,
        );
      case 'Z':
        p.close();
        at = start;
    }
    cubic = nextCubic;
    quad = nextQuad;
  }
  return p;
}

/// A real thing, drawn. Decorative: say what it is in the text beside it.
class ObjectArt extends StatelessWidget {
  final String name;
  final double size;
  final double? level;

  const ObjectArt(this.name, {super.key, this.size = 64, this.level});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DrawingPainter(
      level == null ? Drawing.object(name) : Drawing.glass(level!),
      World.of(context),
      box: 120,
      fine: size >= 52,
    ),
  );
}

/// An icon in the colour of the text beside it.
class AppIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;

  /// What shows through the gaps of a filled icon.
  final Color? hole;

  const AppIcon(this.name, {super.key, this.size = 24, this.color, this.hole});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DrawingPainter(
      Drawing.icon(name),
      World.of(context),
      box: 24,
      ink: color ?? DefaultTextStyle.of(context).style.color,
      hole: hole,
      mirror:
          mirroredIcons.contains(name) &&
          Directionality.of(context) == TextDirection.rtl,
    ),
  );
}

/// His head, looking over an edge: you are here.
class PetHead extends StatelessWidget {
  final double width;

  const PetHead({super.key, this.width = 52});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 55 / 64),
    painter: _DrawingPainter(Drawing.head, World.of(context), box: 64),
  );
}

class _DrawingPainter extends CustomPainter {
  final Drawing drawing;
  final World world;
  final double box;
  final bool fine;
  final bool mirror;
  final Color? ink;
  final Color? hole;

  _DrawingPainter(
    this.drawing,
    this.world, {
    required this.box,
    this.fine = true,
    this.mirror = false,
    this.ink,
    this.hole,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / box;
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.scale(k);
    drawing.paint(canvas, world, fine: fine, ink: ink, hole: hole);
  }

  @override
  bool shouldRepaint(_DrawingPainter old) =>
      old.drawing != drawing ||
      old.world != world ||
      old.ink != ink ||
      old.hole != hole ||
      old.mirror != mirror;
}
