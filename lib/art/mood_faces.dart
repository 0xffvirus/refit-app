import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../widgets/ui.dart';
import 'drawing.dart';

/// Fill, shade, outline and how high the eyes are, heavy to bright.
final _faces = <(Color, Color, Path, double)>[
  (
    const Color(0xFF2585C9),
    const Color(0xFF1B5F94),
    svgPath(
      'M50 30C72 30 82 48 92 66C100 82 88 92 50 92C12 92 0 82 8 66C18 48 28 30 50 30Z',
    ),
    64,
  ),
  (
    const Color(0xFF8FD5FF),
    const Color(0xFF4FBBFF),
    svgPath(
      'M50 20C76 20 90 42 92 64C94 84 80 92 50 92C20 92 6 84 8 64C10 42 24 20 50 20Z',
    ),
    56,
  ),
  (
    const Color(0xFFFBE6B0),
    const Color(0xFFDCBC74),
    svgPath(
      'M50 12C82 12 92 24 92 52C92 82 82 92 50 92C18 92 8 82 8 52C8 24 18 12 50 12Z',
    ),
    48,
  ),
  (
    const Color(0xFFFF8A4C),
    const Color(0xFFDE6429),
    Path()..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: 42)),
    46,
  ),
  (
    const Color(0xFFCDFF00),
    const Color(0xFF8FBE0C),
    svgPath(
      'M50 3L61 13L75 9L81 23L95 27L91 42L101 53L90 63L92 78L77 81L69 94L55 88L42 96L32 84L17 83L17 68L5 59L14 46L9 32L23 26L28 12L42 15Z',
    ),
    48,
  ),
];
final _shade = svgPath('M100 20Q92 86 20 88L30 104H110V20Z');

/// How somebody feels, 1 to 5. The face is the person's, not the pet's, so it
/// looks the same with and without him.
class MoodFace extends StatelessWidget {
  final int mood;
  final double size;

  const MoodFace(this.mood, {super.key, required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _FacePainter(mood));
}

class _FacePainter extends CustomPainter {
  final int mood;

  const _FacePainter(this.mood);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final (fill, shade, outline, y) = _faces[mood - 1];
    final skin = Paint()..color = fill;
    final line = Paint()
      ..color = petInk
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(outline, skin)
      ..save()
      ..clipPath(outline)
      ..drawPath(_shade, Paint()..color = shade)
      ..restore();

    for (final (x, side) in const [(32.0, 1), (66.0, -1)]) {
      if (mood == 5) {
        canvas.drawPath(
          Path()
            ..moveTo(x - 9, y + 2)
            ..quadraticBezierTo(x, y - 13, x + 9, y + 2),
          line..strokeWidth = 6,
        );
        continue;
      }
      final lid = y + const [-1, -3, -7, -12][mood - 1];
      final tilt = side * const [4, 1.5, 0, 0][mood - 1];
      canvas
        ..drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 20, height: 22),
          Paint()..color = const Color(0xFFFFFFF4),
        )
        ..drawCircle(
          Offset(
            x + const [-1, 0, 1.5, 2][mood - 1],
            y + const [5, 3, 1, 0][mood - 1],
          ),
          5.5,
          Paint()..color = petInk,
        )
        ..drawPath(
          Path()
            ..moveTo(x - 11, lid + tilt)
            ..lineTo(x + 11, lid - tilt)
            ..lineTo(x + 11, y - 14)
            ..lineTo(x - 11, y - 14)
            ..close(),
          skin,
        );
      if (mood < 4) {
        canvas.drawLine(
          Offset(x - 11, lid + tilt),
          Offset(x + 11, lid - tilt),
          line..strokeWidth = 3.5,
        );
      }
    }

    line.strokeWidth = 5;
    if (mood < 5) {
      final (half, from, to) = const [
        (10, 21, 15),
        (10, 21, 19),
        (12, 20, 20),
        (16, 17, 32),
      ][mood - 1];
      canvas.drawPath(
        Path()
          ..moveTo(50.0 - half, y + from)
          ..quadraticBezierTo(50, y + to, 50.0 + half, y + from),
        line,
      );
      return;
    }
    final mouth = Path()
      ..moveTo(32, y + 12)
      ..lineTo(68, y + 12)
      ..quadraticBezierTo(66, y + 34, 50, y + 34)
      ..quadraticBezierTo(34, y + 34, 32, y + 12)
      ..close();
    canvas
      ..drawPath(mouth, Paint()..color = petInk)
      ..drawPath(
        Path()
          ..moveTo(42, y + 30)
          ..quadraticBezierTo(50, y + 22, 58, y + 30)
          ..quadraticBezierTo(50, y + 35, 42, y + 30)
          ..close(),
        Paint()..color = const Color(0xFFFF8A8A),
      )
      ..drawPath(mouth, line);
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.mood != mood;
}

/// Five faces to pick from. The one that is picked stands out. 0 means none.
class MoodPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const MoodPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final cell = (box.maxWidth / 5).clamp(44.0, 92.0);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var mood = 1; mood <= 5; mood++)
              Pressable(
                label: l.moodLabels[mood],
                selected: value == mood,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(mood);
                },
                child: SizedBox(
                  width: cell,
                  height: cell * 1.2,
                  child: AnimatedOpacity(
                    opacity: value == 0 || value == mood ? 1 : 0.7,
                    duration: const Duration(milliseconds: 200),
                    child: AnimatedScale(
                      scale: value == mood
                          ? 1.24
                          : value == 0
                          ? 0.9
                          : 0.74,
                      alignment: const Alignment(0, 0.8),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: MoodFace(mood, size: cell),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
