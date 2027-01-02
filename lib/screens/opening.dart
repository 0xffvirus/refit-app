import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../art/brand.dart';
import '../l10n/app_localizations.dart';

/// The symbol wakes up, looks around and hops, and the app opens from it. It
/// starts as the picture the phone shows while the app loads, in the same
/// place and size (see `tool/brand.dart`).
class Opening extends StatefulWidget {
  /// The app behind it. It opens when this is there, whatever came of it.
  final Future<void> ready;
  final VoidCallback onDone;

  const Opening({super.key, required this.ready, required this.onDone});

  /// The size of the symbol, here and in the launch pictures.
  static const symbol = 200.0;

  @override
  State<Opening> createState() => _OpeningState();
}

class _OpeningState extends State<Opening> with TickerProviderStateMixin {
  static const _length = 1240;
  static const _spring = Cubic(0.3, 1.4, 0.5, 1);

  late final _wake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _length),
  );
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    await _wake.forward();
    await widget.ready.catchError((_) {});
    if (mounted) await _open.animateTo(1, curve: Curves.easeInCubic);
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _wake.dispose();
    _open.dispose();
    super.dispose();
  }

  /// How far something is that starts at [from] and takes [length], in
  /// milliseconds.
  double _at(int from, int length, [Curve curve = Curves.easeOut]) =>
      curve.transform(((_wake.value * _length - from) / length).clamp(0, 1));

  /// The value at [t] on a line through [stops].
  static double _along(double t, List<(double, double)> stops) {
    for (var i = 1; i < stops.length; i++) {
      final (from, a) = stops[i - 1];
      final (to, b) = stops[i];
      if (t <= to) return a + (b - a) * (t - from) / (to - from);
    }
    return stops.last.$2;
  }

  @override
  Widget build(BuildContext context) {
    final arabic = AppLocalizations.of(context).isArabic;
    const size = Opening.symbol;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark,
      child: AbsorbPointer(
        child: AnimatedBuilder(
          animation: Listenable.merge([_wake, _open]),
          builder: (context, _) {
            final eyes = _at(0, 560);
            final hop = _at(560, 440, Curves.easeInOut);
            final name = _at(760, 320, _spring);
            return ClipPath(
              clipper: _Hole(_open.value),
              child: ColoredBox(
                color: brandLime,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform(
                      alignment: Alignment.center,
                      transform:
                          Matrix4.translationValues(
                            0,
                            _along(hop, [
                              (0, 0),
                              (.22, 0),
                              (.55, -70),
                              (.84, 0),
                              (1, 0),
                            ]),
                            0,
                          )..scaleByDouble(
                            _along(hop, [
                              (0, 1),
                              (.22, 1.1),
                              (.55, .95),
                              (.84, 1.07),
                              (1, 1),
                            ]),
                            _along(hop, [
                              (0, 1),
                              (.22, .84),
                              (.55, 1.07),
                              (.84, .9),
                              (1, 1),
                            ]),
                            1,
                            1,
                          ),
                      child: CustomPaint(
                        size: const Size.square(size),
                        painter: SymbolPainter(
                          brandInk,
                          Face(
                            lids: _along(_at(0, 420), [
                              (0, .06),
                              (.35, .06),
                              (1, 1),
                            ]),
                            pupils: _along(eyes, [
                              (0, 0),
                              (.4, 0),
                              (.5, 1),
                              (1, 1),
                            ]),
                            glance: _along(eyes, [
                              (0, 0),
                              (.5, 0),
                              (.7, -7),
                              (1, 0),
                            ]),
                            up: lerpDouble(
                              Face.asleep.up,
                              1,
                              _at(120, 360, _spring),
                            )!,
                            fold: lerpDouble(
                              Face.asleep.fold,
                              1,
                              _at(180, 420, _spring),
                            )!,
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, size / 2 + 68 + 46 * (1 - name)),
                      child: Opacity(
                        opacity: name.clamp(0, 1),
                        child: Wordmark(arabic: arabic, height: 76),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Everything but a circle in the middle, which grows over the whole screen.
class _Hole extends CustomClipper<Path> {
  final double value;

  const _Hole(this.value);

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(
      Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: value * size.center(Offset.zero).distance,
      ),
    );

  @override
  bool shouldReclip(_Hole old) => old.value != value;
}
