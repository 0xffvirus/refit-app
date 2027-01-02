import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';

/// Weight over time as land with a ball on it. The edge goes through every
/// real number, and the ball rolls to the day under the finger.
class Hill extends StatefulWidget {
  /// Oldest first, at least one.
  final List<(DateTime, double)> points;
  final double? goal;

  /// Land kept free at the bottom, where buttons lie on it.
  final double low;
  final ValueChanged<int> onPick;

  const Hill({
    super.key,
    required this.points,
    required this.low,
    required this.onPick,
    this.goal,
  });

  @override
  State<Hill> createState() => _HillState();
}

class _HillState extends State<Hill> with SingleTickerProviderStateMixin {
  late int _at = widget.points.length - 1;

  /// Which point the ball is at, as a part of the width.
  late final _ball = AnimationController.unbounded(
    vsync: this,
    value: _partOf(_at),
  );

  @override
  void didUpdateWidget(Hill old) {
    super.didUpdateWidget(old);
    if (listEquals(old.points, widget.points)) return;
    _at = widget.points.length - 1;
    _ball.value = _partOf(_at);
  }

  @override
  void dispose() {
    _ball.dispose();
    super.dispose();
  }

  int get _span => max(1, _daysAgo(widget.points.first.$1));
  static int _daysAgo(DateTime d) {
    final now = DateTime.now();
    return DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  }

  /// 0 is the first day and 1 is today.
  double _partOf(int i) => 1 - _daysAgo(widget.points[i].$1) / _span;

  void _pick(int i) {
    if (i == _at) return;
    HapticFeedback.selectionClick();
    setState(() => _at = i);
    if (MediaQuery.disableAnimationsOf(context)) {
      _ball.value = _partOf(i);
    } else {
      _ball.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 240, damping: 26),
          _ball.value,
          _partOf(i),
          _ball.velocity,
        ),
      );
    }
    widget.onPick(i);
  }

  void _follow(double x, double width) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final part =
        ((rtl ? width - x : x) - _HillPainter.left) /
        (width - _HillPainter.left - _HillPainter.right);
    var best = 0;
    for (var i = 1; i < widget.points.length; i++) {
      if ((_partOf(i) - part).abs() < (_partOf(best) - part).abs()) best = i;
    }
    _pick(best);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String say(int i) =>
        '${weightOf(widget.points[i].$2)} ${l.kg}, '
        '${l.longDate(widget.points[i].$1)}';
    final last = widget.points.length - 1;
    return Semantics(
      slider: true,
      label: l.weightOverTime,
      value: say(_at),
      increasedValue: say(min(last, _at + 1)),
      decreasedValue: say(max(0, _at - 1)),
      onIncrease: () => _pick(min(last, _at + 1)),
      onDecrease: () => _pick(max(0, _at - 1)),
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _follow(d.localPosition.dx, box.maxWidth),
          onHorizontalDragStart: (d) =>
              _follow(d.localPosition.dx, box.maxWidth),
          onHorizontalDragUpdate: (d) =>
              _follow(d.localPosition.dx, box.maxWidth),
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _HillPainter(
                points: [
                  for (final (i, (_, value)) in widget.points.indexed)
                    (_partOf(i), massShown(value)),
                ],
                start: widget.points.first.$1,
                span: _span,
                goal: switch (widget.goal) {
                  null => null,
                  final goal => massShown(goal),
                },
                low: widget.low,
                ball: _ball,
                world: World.of(context),
                l: l,
                rtl: Directionality.of(context) == TextDirection.rtl,
                text: DefaultTextStyle.of(context).style,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HillPainter extends CustomPainter {
  static const left = 62.0, right = 34.0, _top = 30.0;

  /// How far along, and the weight as it is shown.
  final List<(double, double)> points;
  final DateTime start;
  final int span;
  final double? goal;
  final double low;
  final Animation<double> ball;
  final World world;
  final AppLocalizations l;
  final bool rtl;
  final TextStyle text;

  _HillPainter({
    required this.points,
    required this.start,
    required this.span,
    required this.goal,
    required this.low,
    required this.ball,
    required this.world,
    required this.l,
    required this.rtl,
    required this.text,
  }) : super(repaint: ball);

  @override
  void paint(Canvas canvas, Size size) {
    final values = [for (final (_, v) in points) v, ?goal];
    final lowest = values.reduce(min), highest = values.reduce(max);
    final floor = size.height - low - 40;
    // Room for a label on every line.
    final lines = ((floor - _top) / 28 - 1).clamp(1, 5);
    final step = const [
      0.5, 1.0, 2.0, 5.0, 10.0, 20.0, //
    ].firstWhere((s) => (highest - lowest) / s <= lines, orElse: () => 50);
    final a = ((lowest - step * 0.2) / step).floor() * step;
    var z = (highest / step).ceil() * step;
    if (z <= a) z = a + step;
    double x(double part) => left + part * (size.width - left - right);
    double y(double kg) => _top + (z - kg) / (z - a) * (floor - _top);
    double flip(double x) => rtl ? size.width - x : x;

    final edge = [
      Offset(0, y(points.first.$2)),
      for (final (part, kg) in points) Offset(x(part), y(kg)),
      Offset(size.width, y(points.last.$2)),
    ];
    final land = Path()..moveTo(flip(edge.first.dx), edge.first.dy);
    for (final p in edge.skip(1)) {
      land.lineTo(flip(p.dx), p.dy);
    }
    land
      ..lineTo(flip(size.width), size.height)
      ..lineTo(flip(0), size.height)
      ..close();

    void scale(Color color) {
      for (var v = a; v <= z + 0.001; v += step) {
        canvas.drawLine(
          Offset(flip(left - 6), y(v)),
          Offset(flip(size.width), y(v)),
          Paint()
            ..color = color.withValues(alpha: 0.3)
            ..strokeWidth = 2,
        );
        final t = _text(formatNumber(v, decimals: 1), color);
        t.paint(
          canvas,
          Offset(rtl ? size.width - 18 - t.width : 18, y(v) - t.height / 2),
        );
      }
      if (goal case final goal?) {
        final paint = Paint()..color = color;
        for (var at = left - 6; at < size.width; at += 9) {
          canvas.drawCircle(Offset(flip(at), y(goal)), 2, paint);
        }
        final t = _text(
          '${l.goal} ${formatNumber(goal, decimals: 1)}',
          color,
          19,
        );
        t.paint(
          canvas,
          Offset(rtl ? 18 : size.width - 18 - t.width, y(goal) - t.height - 4),
        );
      }
    }

    scale(world.ink);
    canvas.drawPath(land, Paint()..color = world.ink);
    canvas.save();
    canvas.clipPath(land);
    scale(world.field);
    canvas.restore();
    if (points.length < 30) {
      for (final p in edge.sublist(1, edge.length - 1)) {
        canvas.drawCircle(
          Offset(flip(p.dx), p.dy),
          4.5,
          Paint()..color = world.deeper,
        );
      }
    }
    _dates(canvas, size, floor, x, flip);

    // The ball, resting on the edge.
    final at = x(ball.value);
    var under = edge.last.dy;
    for (var i = 1; i < edge.length; i++) {
      if (edge[i].dx < at) continue;
      final (p, q) = (edge[i - 1], edge[i]);
      final part = q.dx == p.dx ? 1.0 : (at - p.dx) / (q.dx - p.dx);
      under = p.dy + (q.dy - p.dy) * part;
      break;
    }
    final c = Offset(flip(at), under - 14);
    canvas
      ..drawCircle(c, 17.5, Paint()..color = world.ink)
      ..drawCircle(c, 12.5, Paint()..color = const Color(0xFFCDFF00))
      ..drawCircle(
        c + const Offset(-5, -6),
        4,
        Paint()..color = const Color(0xB3FFFDF6),
      );
  }

  /// Today, and as many days or months as fit beside it.
  void _dates(
    Canvas canvas,
    Size size,
    double floor,
    double Function(double) x,
    double Function(double) flip,
  ) {
    var free = size.width - 8;
    bool put(double part, String words) {
      final t = _text(words, world.field);
      final middle = min(x(part), size.width - 8 - t.width / 2);
      if (middle + t.width / 2 > free || middle - t.width / 2 < 8) return false;
      free = middle - t.width / 2 - 14;
      t.paint(canvas, Offset(flip(middle) - t.width / 2, floor + 12));
      return true;
    }

    put(1, l.today);
    final today = addDays(DateTime.now(), 0);
    double part(int ago) => 1 - ago / span;
    if (span <= 31) {
      for (var ago = 7; ago <= span; ago += 7) {
        put(part(ago), l.shortMonthDay(addDays(today, -ago)));
      }
    } else {
      final skip = span > 800
          ? 12
          : span > 400
          ? 4
          : span > 200
          ? 2
          : 1;
      for (
        var month = DateTime(today.year, today.month);
        month.isAfter(start);
        month = DateTime(month.year, month.month - 1)
      ) {
        if ((month.month - 1) % skip != 0) continue;
        put(
          1 - today.difference(month).inDays / span,
          skip == 12 ? '${month.year}' : l.monthShort(month),
        );
      }
    }
  }

  TextPainter _text(String words, Color color, [double size = 17]) =>
      TextPainter(
        text: TextSpan(
          text: words,
          style: text.copyWith(
            fontSize: size,
            height: 1.2,
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      )..layout();

  @override
  bool shouldRepaint(_HillPainter old) => true;
}
