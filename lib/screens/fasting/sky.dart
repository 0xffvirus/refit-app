import 'dart:math';
import 'package:flutter/material.dart';
import '../../art/drawing.dart';
import '../../utils/world.dart';

/// The hours of one fasting day, counted from its midnight: dawn, sunset and
/// the next dawn.
typedef SkyHours = ({double dawn, double iftar, double next});

/// The colours at one moment: three bands of sky, the far hills, the near one,
/// and the text over them.
typedef SkyTones = List<Color>;

Color _c(int rgb) => Color(0xFF000000 | rgb);

/// What the sky looks like at [x]. Keyed to dawn and sunset, so it is right in
/// winter and in summer.
SkyTones skyTones(SkyHours h, double x) {
  final keys = <(double, List<int>)>[
    (h.dawn, [0x380720, 0x7B2A4C, 0xDB6A94, 0x4C0D2A, 0x2B0517, 0xFFE4EE]),
    (
      h.dawn + 1.8,
      [0x8FD5FF, 0xC9E6E4, 0xFBE6B0, 0xEBCB82, 0x7B2A4C, 0x33260A],
    ),
    (
      (h.dawn + h.iftar) / 2,
      [0x8FD5FF, 0xBFE4F0, 0xFFF4D3, 0xEBCB82, 0x7B2A4C, 0x33260A],
    ),
    (
      h.iftar - 2.27,
      [0xFBE6B0, 0xFFD9A0, 0xFFC79F, 0xE66C2D, 0x4C0D2A, 0x33260A],
    ),
    (
      h.iftar - 0.57,
      [0xFF9DBE, 0xFF8A4C, 0xFFD25E, 0x8E3157, 0x380720, 0x38041C],
    ),
    (h.iftar, [0x4C0D2A, 0xA9476F, 0xFF8A4C, 0x380720, 0x25030F, 0xFFF4D3]),
    (
      h.iftar + 1.33,
      [0x10120C, 0x2B0517, 0x4C0D2A, 0x380720, 0x1C020C, 0xFFF4D3],
    ),
    (
      h.next - 1.2,
      [0x10120C, 0x2B0517, 0x4C0D2A, 0x380720, 0x1C020C, 0xFFF4D3],
    ),
    (h.next, [0x380720, 0x7B2A4C, 0xDB6A94, 0x4C0D2A, 0x2B0517, 0xFFE4EE]),
  ];
  var i = 1;
  while (i < keys.length - 1 && keys[i].$1 <= x) {
    i++;
  }
  final (from, a) = keys[i - 1];
  final (to, b) = keys[i];
  final k = ((x - from) / (to - from)).clamp(0.0, 1.0);
  return [
    for (var j = 0; j < a.length; j++) Color.lerp(_c(a[j]), _c(b[j]), k)!,
  ];
}

/// The sky over a small town, with the sun where the day is and a table that
/// is set and waits. Drawn 390 wide.
class SkyPainter extends CustomPainter {
  static const horizon = 450.0;
  static const ground = horizon + 84;

  final SkyHours hours;
  final double x;
  final SkyTones tones;
  final bool mirror;

  SkyPainter(this.hours, this.x, this.tones, {required this.mirror});

  static final _random = Random(5);
  static final _stars = [
    for (var i = 0; i < 30; i++)
      (
        Offset(
          _random.nextDouble() * 390,
          204 + _random.nextDouble() * (horizon - 314),
        ),
        i % 5 == 0 ? 3.2 : 1.8,
      ),
  ];

  /// Where the sun stands at [x].
  static Offset sunAt(SkyHours h, double x) {
    // It comes up a little after dawn.
    final up = ((x - h.dawn - 0.9) / (h.iftar - h.dawn - 0.9)).clamp(-0.2, 1.1);
    return Offset(
      34 + up * 300,
      horizon - 6 - sin(pi * up) * 186 + max(0, x - h.iftar) * 70,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.scale(size.width / 390);
    final bottom = size.height / size.width * 390;
    Paint fill(Color c) => Paint()..color = c;
    const cream = Color(0xFFFBE6B0), gold = Color(0xFFFFD25E);
    void band(double y, Color color, List<double> c) => canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..cubicTo(130, y + c[0], c[1], y + c[2], 390, y + c[3])
        ..lineTo(390, horizon + 60)
        ..lineTo(0, horizon + 60)
        ..close(),
      fill(color),
    );

    canvas.drawRect(const Rect.fromLTWH(0, 0, 390, 510), fill(tones[0]));
    band(horizon - 210, tones[1], const [-22, 260, 22, -4]);
    band(horizon - 96, tones[2], const [20, 250, -22, 4]);

    final dark =
        (x < (hours.dawn + hours.iftar) / 2
                ? (hours.dawn + 0.9 - x) / 0.9
                : (x - hours.iftar) / 0.9)
            .clamp(0.0, 1.0);
    if (dark > 0) {
      for (final (at, r) in _stars) {
        canvas.drawCircle(at, r, fill(cream.withValues(alpha: dark)));
      }
    }
    final sun = sunAt(hours, x);
    if (sun.dy < horizon + 60) canvas.drawCircle(sun, 40, fill(gold));
    if (x > hours.iftar && dark > 0) {
      final p = (x - hours.iftar) / (hours.next - hours.iftar);
      canvas
        ..saveLayer(null, fill(Colors.black.withValues(alpha: dark)))
        ..translate(8 + p * 300, horizon - 146 - sin(pi * p) * 90)
        ..scale(0.7);
      Drawing.object('moon').paint(canvas, World.wine);
      canvas.restore();
    }

    const h = horizon;
    canvas
      ..drawPath(
        svgPath(
          'M0 ${h}C70 ${h - 40} 130 ${h - 34} 190 ${h - 8}S320 ${h - 34} 390 ${h - 4}V${h + 90}H0Z '
          'M262 ${h - 6}V${h - 46}H290V${h - 62}H322V${h - 34}H346V${h}Z '
          'M52 ${h - 16}V${h - 52}H84V${h - 20}Z',
        ),
        fill(tones[3]),
      )
      ..drawPath(
        svgPath(
          'M0 ${h + 74}C90 ${h + 40} 190 ${h + 46} 270 ${h + 66}'
          'S360 ${h + 76} 390 ${h + 64}V${bottom + 1}H0Z',
        ),
        fill(tones[4]),
      );
    final lights = (dark * 3).clamp(0.0, 1.0);
    if (lights > 0) {
      for (final (dx, dy) in const [
        (272.0, 34.0), (300.0, 50.0), (300.0, 30.0), (330.0, 22.0), //
        (64.0, 40.0),
      ]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(dx, h - dy, 9, 11),
            const Radius.circular(2),
          ),
          fill(gold.withValues(alpha: lights)),
        );
      }
    }

    // The table.
    const g = ground;
    canvas
      ..drawRect(
        const Rect.fromLTRB(222, g - 30, 352, g - 21),
        fill(const Color(0xFF9A5833)),
      )
      ..drawRect(
        const Rect.fromLTRB(234, g - 21, 243, g + 6),
        fill(const Color(0xFF6F3A1E)),
      )
      ..drawRect(
        const Rect.fromLTRB(331, g - 21, 340, g + 6),
        fill(const Color(0xFF6F3A1E)),
      );
    for (final (name, at, size) in const [
      ('dates', 262.0, 62.0),
      ('glass', 318.0, 54.0),
    ]) {
      canvas
        ..save()
        ..translate(at - size / 2, g - 30 - size * 112 / 120)
        ..scale(size / 120);
      Drawing.object(name).paint(canvas, World.wine);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(SkyPainter old) =>
      old.x != x || old.hours != hours || old.mirror != mirror;
}
