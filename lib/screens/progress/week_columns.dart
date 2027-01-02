import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/dates.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';

/// Seven days from zero, Sunday first. Touch one to read it.
class WeekColumns extends StatelessWidget {
  final DateTime sunday;

  /// Null on a day without an entry.
  final List<double?> values;
  final double? goal;
  final String? goalLabel;

  /// The value at the top, when that is not the highest one.
  final double? max;
  final int selected;
  final ValueChanged<int> onSelect;

  /// What a screen reader says for a day.
  final String Function(int day) say;

  /// A day that gets a check mark.
  final bool Function(double value)? full;

  const WeekColumns({
    super.key,
    required this.sunday,
    required this.values,
    required this.selected,
    required this.onSelect,
    required this.say,
    this.goal,
    this.goalLabel,
    this.max,
    this.full,
  });

  /// The height of the names of the days.
  static const names = 34.0;

  /// How tall a column is where [top] fills the [room].
  static double heightOf(double? value, double top, double room) =>
      value == null || room < 6 ? 4 : (value / top * room).clamp(6, room);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = World.of(context);
    final highest = [
      for (final v in values) v ?? 0.0,
      goal ?? 0.0,
    ].reduce((a, b) => a > b ? a : b);
    final top = max ?? (highest == 0 ? 1.0 : highest * 1.06);
    final now = DateTime.now();
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxHeight - names;
        return Stack(
          // The label of a goal near the top stands above it.
          clipBehavior: Clip.none,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, value) in values.indexed) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: addDays(sunday, i).isAfter(now)
                        ? _name(l, i, false)
                        : Pressable(
                            label: say(i),
                            selected: i == selected,
                            scale: 1,
                            radius: 12,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onSelect(i);
                            },
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _bar(world, i, value, room, top),
                                _name(l, i, i == selected),
                              ],
                            ),
                          ),
                  ),
                ],
              ],
            ),
            if (goal case final goal?)
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: names + goal / top * room,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (goalLabel != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              goalLabel!,
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        CustomPaint(
                          size: const Size(double.infinity, 4),
                          painter: DotsPainter(world.ink),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _bar(World world, int i, double? value, double room, double top) {
    final on = i == selected;
    final tall = heightOf(value, top, room);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: tall),
      duration: Duration(milliseconds: 380 + i * 35),
      curve: Curves.easeOutCubic,
      builder: (context, height, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: MediaQuery.disableAnimationsOf(context) ? tall : height,
        padding: const EdgeInsets.only(top: 10),
        decoration: BoxDecoration(
          color: on
              ? world.ink
              : world == World.done
              ? world.deep
              : world.deeper,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(12),
            bottom: Radius.circular(4),
          ),
        ),
        child: value != null && height > 40 && (full?.call(value) ?? false)
            ? Align(
                alignment: Alignment.topCenter,
                child: AppIcon(
                  'check',
                  size: 24,
                  color: on ? world.field : world.ink,
                ),
              )
            : null,
      ),
    );
  }

  Widget _name(AppLocalizations l, int i, bool on) => ExcludeSemantics(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: names,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                l.weekdaysShort[i],
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: on ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// A line of round dots.
class DotsPainter extends CustomPainter {
  final Color color;

  const DotsPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 2.0; x < size.width; x += 9) {
      canvas.drawCircle(Offset(x, size.height / 2), 2, paint);
    }
  }

  @override
  bool shouldRepaint(DotsPainter old) => old.color != color;
}
