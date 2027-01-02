import 'dart:math';
import 'package:flutter/material.dart';
import 'drawing.dart';

/// The field and the drawing of the brand.
const brandLime = Color(0xFFCDFF00);
const brandInk = Color(0xFF1B2A05);

/// The icons of the app to choose from, on iPhone only. `tool/brand.dart` draws
/// them, and Xcode knows them by [asset], so never rename one.
enum AppIconStyle {
  lime(null, brandLime, brandInk),
  night('AppIconNight', Color(0xFF14180C), brandLime),
  water('AppIconWater', Color(0xFF4FBBFF), Color(0xFF04273F)),
  food('AppIconFood', Color(0xFFFF8A4C), Color(0xFF431500)),
  move('AppIconMove', Color(0xFFFF9DBE), Color(0xFF4C0D2A));

  /// Null for the one the app comes with.
  final String? asset;
  final Color field, ink;

  const AppIconStyle(this.asset, this.field, this.ink);
}

/// How his symbol looks: everything at rest when nothing is said. It wakes up
/// by moving these from [asleep] to [awake].
class Face {
  /// How far the eyes are open, and the pupils seen and turned.
  final double lids, pupils, glance;

  /// How far the long and the folded ear are up.
  final double up, fold;

  const Face({
    this.lids = 1,
    this.pupils = 1,
    this.glance = 0,
    this.up = 1,
    this.fold = 1,
  });

  static const awake = Face();
  static const asleep = Face(lids: 0.06, pupils: 0, up: 0.45, fold: 0.5);
}

final _up = svgPath(
  'M59 74C59 50 55 38 51 24C48 12 38 8 33 15C28 23 36 42 41 60Z',
);
final _fold = svgPath(
  'M61 74C60 48 64 26 76 18C88 11 101 18 102 30C103 40 96 45 91 41'
  'C86 37 84 33 79 37C75 41 76 50 77 60Z',
);
final _head = Path()
  ..addOval(Rect.fromCircle(center: const Offset(36, 77), radius: 27))
  ..addOval(Rect.fromCircle(center: const Offset(84, 77), radius: 27))
  ..addPath(svgPath('M46 58H74V96C74 103 46 103 46 96Z'), Offset.zero);
final _eyes = svgPath(
  'M22 68.5H52A15.5 15.5 0 1 1 22 68.5Z M68 68.5H98A15.5 15.5 0 1 1 68 68.5Z',
);

/// The Ears, in one colour and 120 × 120. The eyes are holes, so what is
/// behind shows through them.
void paintSymbol(Canvas canvas, Color color, [Face face = Face.awake]) {
  final paint = Paint()..color = color;
  void ear(Path path, Offset at, double turn, double flat, double up) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn * (1 - up) * pi / 180)
      ..scale(1, flat + (1 - flat) * up)
      ..translate(-at.dx, -at.dy)
      ..drawPath(path, paint)
      ..restore();
  }

  canvas.saveLayer(const Rect.fromLTWH(-60, -60, 240, 240), Paint());
  ear(_up, const Offset(48, 66), -38, 0.5, face.up);
  ear(_fold, const Offset(66, 66), 44, 0.45, face.fold);
  canvas
    ..drawPath(_head, paint)
    ..save()
    ..translate(0, 72 * (1 - face.lids))
    ..scale(1, face.lids)
    ..drawPath(_eyes, Paint()..blendMode = BlendMode.clear)
    ..restore();
  if (face.pupils > 0) {
    final pupil = Paint()..color = color.withValues(alpha: face.pupils);
    for (final x in const [39.0, 85.0]) {
      canvas.drawCircle(Offset(x + face.glance, 77.5), 7.8, pupil);
    }
  }
  canvas.restore();
}

class SymbolPainter extends CustomPainter {
  final Color color;
  final Face face;

  const SymbolPainter(this.color, [this.face = Face.awake]);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 120);
    paintSymbol(canvas, color, face);
  }

  @override
  bool shouldRepaint(SymbolPainter old) =>
      old.color != color || old.face != face;
}

/// The name as it is drawn: two of its letters have his ears.
class Wordmark extends StatelessWidget {
  final bool arabic;
  final double height;
  final Color color;

  const Wordmark({
    super.key,
    required this.arabic,
    required this.height,
    this.color = brandInk,
  });

  static const _latin = Rect.fromLTWH(20, -770, 1440, 785);
  static const _arabic = Rect.fromLTWH(-286, -784, 2104, 1004);

  @override
  Widget build(BuildContext context) {
    final box = arabic ? _arabic : _latin;
    return Semantics(
      label: arabic ? 'دبس' : 'Dibs',
      child: CustomPaint(
        size: Size(height * box.width / box.height, height),
        painter: _WordPainter(arabic ? _arabicWord : _latinWord, box, color),
      ),
    );
  }
}

class _WordPainter extends CustomPainter {
  final Path word;
  final Rect box;
  final Color color;

  const _WordPainter(this.word, this.box, this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.height / box.height)
    ..translate(-box.left, -box.top)
    ..drawPath(word, Paint()..color = color);

  @override
  bool shouldRepaint(_WordPainter old) =>
      old.word != word || old.color != color;
}

// Joined, because the ears reach into the letters and turn the other way: in
// one path the two would cancel out and leave a gap.
final _latinWord = Path.combine(PathOperation.union, _letters, _wordEars);

final _letters = svgPath(
  'M231 -114Q198 -114 180 -136Q161 -158 161 -195Q161 -273 231 -273'
  'Q297 -273 297 -195Q297 -157 279 -136Q261 -114 231 -114ZM297 -363'
  'Q264 -398 203 -398Q116 -398 66 -330Q24 -275 24 -196Q24 -104 75 -46'
  'Q122 8 194 8Q258 8 297 -31V-13Q297 0 310 0H417Q430 0 430 -13V-363'
  'H297ZM903 -114Q872 -114 854 -136Q836 -157 836 -195Q836 -273 903 -273'
  'Q972 -273 972 -195Q972 -157 954 -136Q935 -114 903 -114ZM836 -33'
  'Q872 8 937 8Q1023 8 1071 -60Q1110 -115 1110 -196Q1110 -295 1056 -350'
  'Q1009 -398 936 -398Q875 -398 836 -357H704V-13Q704 0 717 0H823'
  'Q836 0 836 -13ZM499 -13Q499 0 512 0H618Q632 0 632 -13V-288'
  'Q632 -339 608 -362Q585 -386 535 -386H512Q499 -386 499 -373ZM491 -484'
  'Q491 -454 512 -433Q533 -412 563 -412Q593 -412 614 -433'
  'Q634 -454 634 -484Q634 -514 613 -535Q592 -556 563 -556'
  'Q533 -556 512 -534Q491 -513 491 -484ZM1143 -116Q1143 -61 1196 -23'
  'Q1242 10 1304 10Q1376 10 1418 -33Q1454 -69 1454 -125'
  'Q1454 -170 1429 -194Q1404 -219 1332 -245Q1289 -260 1289 -274'
  'Q1289 -290 1315 -290Q1357 -290 1407 -269Q1408 -269 1410 -268'
  'Q1417 -265 1421 -265Q1427 -265 1430 -273L1437 -296'
  'Q1447 -329 1438 -348Q1429 -367 1399 -381Q1360 -397 1304 -397'
  'Q1238 -397 1197 -363Q1155 -329 1155 -270Q1155 -223 1181 -196'
  'Q1207 -169 1277 -145Q1320 -130 1320 -117Q1320 -96 1282 -96'
  'Q1228 -96 1178 -128Q1177 -129 1173 -131Q1162 -138 1158 -138'
  'Q1143 -138 1143 -116Z',
);

final _wordEars = svgPath(
  'M303-340C296-470 250-600 262-690'
  'C272-770 352-786 392-716C430-620 430-480 430-340ZM704-340'
  'C700-500 716-640 800-712C880-776 1010-752 1058-656'
  'C1092-584 1066-500 1014-494C966-490 950-544 910-560'
  'C862-578 834-520 831-430L836-340Z',
);

final _arabicWord = svgPath(
  'M1127 -133Q1072 -133 1072 -196V-364Q1072 -378 1056 -378H1045'
  'Q1015 -378 996 -372Q938 -353 938 -272V-188Q938 -119 882 -119'
  'Q827 -119 827 -188V-347Q827 -361 812 -361H800Q771 -361 751 -355'
  'Q694 -336 694 -256V-188Q694 -119 638 -119Q583 -119 583 -188V-332'
  'Q583 -346 567 -346H556Q527 -346 507 -339Q450 -321 450 -240V-78'
  'Q450 5 407 49Q370 88 308 88Q236 88 199 38Q166 -6 166 -78'
  'C166-162 160-216 122-274C78-344-12-392-90-452'
  'C-112-468-120-486-112-512C-74-600-122-664-94-726'
  'C-82-752-92-780-124-776C-186-766-244-720-268-656'
  'C-300-566-262-486-190-424C-128-348-36-318 14-246C44-200 39-130 39-52'
  'Q39 71 123 147Q197 214 308 214Q421 214 494 147Q557 89 576 -7'
  'Q612 10 653 10Q716 10 761 -27Q809 10 884 10Q966 10 1013 -33'
  'Q1055 0 1114 0H1164V-133ZM1187 0Q1285 0 1336 -61Q1378 -112 1378 -196'
  'V-364Q1378 -378 1363 -378H1351Q1322 -378 1302 -372'
  'Q1245 -353 1245 -272V-198Q1245 -133 1190 -133H1153V0ZM1196 58'
  'Q1169 58 1150 77Q1131 96 1131 124Q1131 151 1150 170'
  'Q1169 190 1196 190Q1223 190 1242 171Q1260 152 1260 124'
  'Q1260 96 1242 77Q1223 58 1196 58ZM1621 0Q1711 0 1765 -61'
  'Q1813 -114 1813 -192Q1813 -288 1760 -345Q1714 -395 1644 -397'
  'Q1591 -398 1552 -364Q1516 -333 1513 -290Q1510 -254 1530 -253'
  'Q1535 -253 1543 -257Q1548 -259 1551 -260Q1581 -272 1610 -271'
  'Q1640 -270 1658 -250Q1677 -230 1677 -199Q1677 -171 1661 -152'
  'Q1645 -133 1620 -133H1568Q1513 -133 1483 -103Q1456 -77 1456 -37V-24'
  'Q1456 -9 1461 -4Q1466 0 1483 0Z',
);
