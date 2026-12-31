import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/food_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/fasting_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';

/// The whole day as one line: drinks stand on it, food hangs below it, and a
/// fast is a band along it. The lime mark is now.
class DayLine extends StatelessWidget {
  final DateTime now;

  const DayLine({super.key, required this.now});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fasting = FastingService.instance;
    final water = context.watch<WaterProvider>();
    final food = context.watch<FoodProvider>();
    final day = fasting.dayOf(now);
    final start = fasting.isFastDay(addDays(day, -1))
        ? fasting.timesFor(day).suhoorEnds
        : day;
    final end = fasting.nextDayStart(now);
    double at(DateTime t) =>
        (t.difference(start).inSeconds / end.difference(start).inSeconds).clamp(
          0,
          1,
        );
    final fast = fasting.isFastDay(day) ? fasting.timesFor(day) : null;

    return Semantics(
      label: l.dayLineLabel,
      image: true,
      child: Directionality(
        // Hour labels are placed by hand, so they must not mirror twice.
        textDirection: TextDirection.ltr,
        child: CustomPaint(
          size: const Size(double.infinity, 92),
          painter: _DayLinePainter(
            rtl: Directionality.of(context) == TextDirection.rtl,
            now: at(now),
            fast: fast == null ? null : (at(fast.suhoorEnds), at(fast.iftar)),
            drinks: [
              for (final e in water.entries)
                (at(e.createdAt), min(1, e.amountMl / 750)),
            ],
            foods: [
              if (isSameDay(food.date, day))
                for (final e in food.entries)
                  if (e.name.isNotEmpty)
                    (at(e.createdAt), min(1, e.calories / 800)),
            ],
            hours: [
              for (var h = 0; h <= 30; h += 6)
                if (DateTime(day.year, day.month, day.day, h) case final t
                    when !t.isBefore(start) && !t.isAfter(end))
                  (at(t), '${h % 24}'),
            ],
            font: DefaultTextStyle.of(context).style.fontFamily,
          ),
        ),
      ),
    );
  }
}

class _DayLinePainter extends CustomPainter {
  final bool rtl;
  final double now;
  final (double, double)? fast;
  final List<(double, double)> drinks;
  final List<(double, double)> foods;
  final List<(double, String)> hours;
  final String? font;

  _DayLinePainter({
    required this.rtl,
    required this.now,
    required this.fast,
    required this.drinks,
    required this.foods,
    required this.hours,
    required this.font,
  });

  static const _line = 38.0;
  static const _reach = 32.0;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 2.0;
    double x(double t) => inset + (rtl ? 1 - t : t) * (size.width - inset * 2);
    void bar(double from, double to, double height, Color color) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          min(x(from), x(to)),
          _line - height / 2,
          max(x(from), x(to)),
          _line + height / 2,
          const Radius.circular(2),
        ),
        Paint()..color = color,
      );
    }

    bar(0, 1, 2, AppColors.borderLight);
    bar(0, now, 2, AppColors.textSecondary);
    if (fast case (final from, final to)) {
      bar(from, to, 8, AppColors.surfaceLight);
      if (now > from) bar(from, min(now, to), 8, AppColors.accent);
    }

    void mark(double t, double size, int direction, Color color) {
      final top = _line + direction * 7;
      canvas.drawLine(
        Offset(x(t), top),
        Offset(x(t), top + direction * (4 + size * (_reach - 12))),
        Paint()
          ..color = color
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final (t, amount) in drinks) {
      mark(t, amount, -1, AppColors.water);
    }
    for (final (t, amount) in foods) {
      mark(t, amount, 1, AppColors.food);
    }

    canvas.drawLine(
      Offset(x(now), _line - _reach),
      Offset(x(now), _line + _reach),
      Paint()
        ..color = AppColors.accent
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    for (final (t, label) in hours) {
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: font,
            fontSize: 12,
            color: AppColors.textTertiary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        Offset(
          (x(t) - text.width / 2).clamp(0, size.width - text.width),
          size.height - text.height,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_DayLinePainter old) => true;
}
