// Draws every exercise at three moments and as its small picture, on sheets in
// build/lifts, to look over what was changed in lib/figure:
//
//   flutter test tool/lifts.dart
//   flutter test tool/lifts.dart --dart-define=ONLY=curl,squat
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/figure/athlete.dart';
import 'package:habit_game/figure/lifts.dart';
import 'package:habit_game/utils/world.dart';

const _only = String.fromEnvironment('ONLY');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sheets', () async {
    await (FontLoader('sheet')..addFont(
          File(
            '/usr/share/fonts/liberation/LiberationSans-Regular.ttf',
          ).readAsBytes().then((b) => ByteData.sublistView(b)),
        ))
        .load()
        .catchError((_) {});
    final dir = Directory('build/lifts');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    final keys = [
      for (final key in lifts.keys)
        if (_only.isEmpty || _only.split(',').any(key.contains)) key,
    ];
    const cell = Size(480, 170), across = 3, down = 7;
    for (var page = 0; page * across * down < keys.length; page++) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawColor(World.move.field, BlendMode.src);
      final some = keys.skip(page * across * down).take(across * down);
      for (final (i, key) in some.indexed) {
        final lift = lifts[key]!;
        final at = Offset(
          (i % across) * cell.width,
          (i ~/ across) * cell.height,
        );
        void draw(Rect to, Rect view, double p) {
          final k = min(to.width / view.width, to.height / view.height);
          canvas
            ..save()
            ..clipRect(to)
            ..translate(to.center.dx, to.center.dy)
            ..scale(k)
            ..translate(-view.center.dx, -view.center.dy);
          paintLift(canvas, lift, p, 1, FigureColors.of(World.move));
          canvas.restore();
        }

        for (final (j, p) in const [0.0, 0.5, 1.0].indexed) {
          draw((at + Offset(j * 130, 16)) & const Size(126, 150), lift.box, p);
        }
        final crop = Rect.fromCenter(
          center: lift.crop.center,
          width: lift.crop.longestSide,
          height: lift.crop.longestSide,
        );
        draw(
          (at + const Offset(394, 50)) & const Size(80, 80),
          crop,
          lift.tell,
        );
        (TextPainter(
          text: TextSpan(
            text: key,
            style: const TextStyle(
              fontFamily: 'sheet',
              fontSize: 14,
              color: Color(0xFF000000),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout()).paint(canvas, at + const Offset(4, 0));
      }
      final image = recorder.endRecording().toImageSync(
        (cell.width * across).round(),
        (cell.height * down).round(),
      );
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${dir.path}/${page.toString().padLeft(2, '0')}.png',
      ).writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}
