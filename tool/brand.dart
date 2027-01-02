// Draws the icons, the launch pictures and the App Store pictures from
// lib/art, so that none of them is ever edited by hand:
//
//   flutter test tool/brand.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/art/brand.dart';
import 'package:habit_game/art/drawing.dart';
import 'package:habit_game/pet/pet.dart';
import 'package:habit_game/pet/pet_view.dart';
import 'package:habit_game/screens/habit_tracker/habit_scene.dart';
import 'package:habit_game/screens/opening.dart';
import 'package:habit_game/utils/world.dart';
import 'package:habit_game/widgets/ui.dart';
import 'package:habit_game/widgets/wheel.dart';
import 'package:image/image.dart' as img;
import '../test/app.dart';
import 'package:habit_game/utils/units.dart';

/// Writes [image]. The stores refuse icons and pictures with transparency, so
/// [opaque] ones have none.
Future<void> _save(ui.Image image, String path, {required bool opaque}) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  final picture = img.Image.fromBytes(
    width: image.width,
    height: image.height,
    bytes: data!.buffer,
    numChannels: 4,
  );
  final file = File(path)..createSync(recursive: true);
  file.writeAsBytesSync(
    img.encodePng(opaque ? picture.convert(numChannels: 3) : picture),
  );
}

/// The symbol on [field], or on nothing, in a square of [size] pixels.
Future<void> _symbol(
  String path,
  int size, {
  Color? field,
  Color ink = brandInk,

  /// How much of the square it takes.
  double part = 0.82,
  Face face = Face.awake,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (field != null) canvas.drawColor(field, BlendMode.src);
  canvas
    ..translate(size * (1 - part) / 2, size * (1 - part) / 2)
    ..scale(size * part / 120);
  paintSymbol(canvas, ink, face);
  final image = recorder.endRecording().toImageSync(size, size);
  await _save(image, path, opaque: field != null);
  image.dispose();
}

typedef _Poster = ({
  String name,
  World world,
  (String, String) title,
  (String, String) note,
  Pet Function() pet,

  /// Objects beside him: which, its middle out of 390, below the ground, size.
  List<(String, double, double, double)> art,
  Widget Function(bool arabic) answer,
});

Widget _yes((String, String) text, {(String, String)? later}) => Builder(
  builder: (context) {
    String say((String, String) s) =>
        Directionality.of(context) == TextDirection.rtl ? s.$2 : s.$1;
    return Row(
      children: [
        if (later != null) ...[
          BigButton(
            say(later),
            quiet: true,
            color: World.of(context).field,
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
        Expanded(child: BigButton(say(text), onPressed: () {})),
      ],
    );
  },
);

final _posters = <_Poster>[
  (
    name: '1-water',
    world: World.water,
    title: ('Some water?', 'تشرب ماء؟'),
    note: ('He asks. One tap and it is logged.', 'هو يسأل، وبلمسة يُسجَّل.'),
    pet: () =>
        Pet(x: 246, y: 300, scale: 1.24, flip: true)
          ..be(Habitually.hold, item: 'big'),
    art: [('glass', 84, 4, 120)],
    answer: (_) =>
        _yes(('Yes, 330 ml', 'نعم، 330 مل'), later: ('Later', 'لاحقًا')),
  ),
  (
    name: '2-food',
    world: World.food,
    title: ('What’s for lunch?', 'ماذا على الغداء؟'),
    note: (
      'Kabsa, ful, dates: home food is in there.',
      'الكبسة والفول والتمر، أكل البيت موجود.',
    ),
    pet: () =>
        Pet(x: 196, y: 282, scale: 1.13)..be(Habitually.hold, item: 'kabsa'),
    art: [('ful', 74, 4, 130), ('dates', 316, 22, 124)],
    answer: (_) => _yes(('Kabsa, 700 kcal', 'كبسة، 700 سعرة')),
  ),
  (
    name: '3-workout',
    world: World.move,
    title: ('One more set?', 'جولة أخرى؟'),
    note: (
      'Turn the weight, lift, rest. He lifts too.',
      'لف الوزن وارفع وارتح. وهو يرفع معك.',
    ),
    pet: () => Pet(x: 195, y: 190, scale: 0.88)
      ..load(platesFor(100, 20))
      ..be(Habitually.lift),
    art: [],
    answer: (arabic) => Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Text(
              '100',
              style: TextStyle(
                fontSize: 104,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              arabic ? 'كجم' : 'kg',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        Container(
          height: 96,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: World.move.ink,
            borderRadius: BorderRadius.circular(26),
          ),
          clipBehavior: Clip.antiAlias,
          child: Ruler(
            min: 20,
            max: 260,
            step: 2.5,
            every: 4,
            value: 100,
            label: '',
            say: (v) => '$v',
            onChanged: (_) {},
            inverted: true,
          ),
        ),
      ],
    ),
  ),
  (
    name: '4-fasting',
    world: World.wine,
    title: ('Fasting today?', 'صائم اليوم؟'),
    note: (
      'Suhoor, iftar, and the days to make up.',
      'السحور والإفطار وأيام القضاء.',
    ),
    pet: () => Pet(x: 206, y: 288, scale: 1.16)..be(Habitually.sit),
    art: [('lantern', 84, 2, 150), ('dates', 318, 20, 120)],
    answer: (_) => _yes(('Iftar at 17:16', 'الإفطار 17:16')),
  ),
  (
    name: '5-done',
    world: World.done,
    title: ('You do it,\nhe does it.', 'تفعلها فيفعلها.'),
    note: (
      'Look after yourself and he is looked after.',
      'اعتنِ بنفسك، فتعتني به.',
    ),
    pet: () => Pet(x: 195, y: 288, scale: 1.1)..be(Habitually.cheer),
    art: [],
    answer: (_) => ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 46,
        child: Row(
          spacing: 3,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (world, part) in [
              (World.calm, 3),
              (World.water, 8),
              (World.food, 6),
              (World.water, 3),
              (World.move, 4),
              (World.water, 8),
              (World.food, 9),
            ])
              Expanded(
                flex: part,
                child: ColoredBox(color: world.field),
              ),
          ],
        ),
      ),
    ),
  ),
];

class _PosterView extends StatelessWidget {
  final _Poster poster;
  final bool arabic;

  const _PosterView(this.poster, {required this.arabic});

  @override
  Widget build(BuildContext context) {
    final world = poster.world;
    return Scaffold(
      body: InWorld(
        world,
        child: LayoutBuilder(
          builder: (context, box) {
            // An iPad is wide, so he is larger there and not only further away.
            final k = (box.maxWidth / 390).clamp(1.0, 1.2);
            return Stack(
              children: [
                if (poster.name != '3-workout') ...[
                  PositionedDirectional(
                    end: 12,
                    bottom: 250 * k,
                    child: Container(
                      width: 148 * k,
                      height: 148 * k,
                      decoration: BoxDecoration(
                        color: world.light,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: HabitGround(world, 206 * k, mirror: arabic),
                    ),
                  ),
                ],
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 54 * k,
                  height: 420 * k,
                  child: FittedBox(
                    child: SizedBox(width: 390, height: 420, child: _scene()),
                  ),
                ),
                PositionedDirectional(
                  start: 26,
                  end: 20,
                  top: 48,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        arabic ? poster.title.$2 : poster.title.$1,
                        style: TextStyle(
                          fontSize: arabic ? 72 : 82,
                          height: arabic ? 1.15 : 0.88,
                          letterSpacing: arabic ? 0 : -3,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: arabic ? 6 : 16),
                      Text(
                        arabic ? poster.note.$2 : poster.note.$1,
                        style: TextStyle(
                          fontSize: 25,
                          height: arabic ? 1.45 : 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 28,
                  child: poster.answer(arabic),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _scene() => Stack(
    clipBehavior: Clip.none,
    children: [
      for (final (name, x, below, size) in poster.art)
        PositionedDirectional(
          start: x - size * 0.625,
          // The feet of an object are at 112 of its 120.
          top: 282 + below - size * 1.25 * 112 / 120 + 14,
          child: ObjectArt(name, size: size * 1.25),
        ),
      Positioned.fill(child: PetView(poster.pet())),
    ],
  );
}

void main() {
  testWidgets('icons and launch pictures', (tester) async {
    const ios = 'ios/Runner/Assets.xcassets';
    const android = 'android/app/src/main/res/drawable-nodpi';
    await tester.runAsync(() async {
      await _symbol(
        '$ios/AppIcon.appiconset/light.png',
        1024,
        field: brandLime,
      );
      await _symbol(
        '$ios/AppIcon.appiconset/dark.png',
        1024,
        field: const Color(0xFF14180C),
        ink: brandLime,
      );
      await _symbol(
        '$ios/AppIcon.appiconset/tinted.png',
        1024,
        field: const Color(0xFF000000),
        ink: const Color(0xFFFFFFFF),
      );
      for (final style in AppIconStyle.values) {
        if (style.asset case final asset?) {
          await _symbol(
            '$ios/$asset.appiconset/icon.png',
            1024,
            field: style.field,
            ink: style.ink,
          );
        }
      }
      for (final (i, scale) in const ['', '@2x', '@3x'].indexed) {
        await _symbol(
          '$ios/DibsLaunch.imageset/DibsLaunch$scale.png',
          Opening.symbol.round() * (i + 1),
          part: 1,
          face: Face.asleep,
        );
      }
      // An adaptive icon shows the middle 72 of 108.
      await _symbol('$android/symbol.png', 648, part: 0.82 * 72 / 108);
      // The picture of the launch screen is 288 wide.
      await _symbol(
        '$android/opening.png',
        1152,
        part: Opening.symbol / 288,
        face: Face.asleep,
      );
      for (final (path, size) in const [
        ('web/favicon.png', 32),
        ('web/icons/Icon-192.png', 192),
        ('web/icons/Icon-512.png', 512),
        ('web/icons/Icon-maskable-192.png', 192),
        ('web/icons/Icon-maskable-512.png', 512),
        ('AppIcons/appstore.png', 1024),
        ('AppIcons/playstore.png', 512),
      ]) {
        await _symbol(
          path,
          size,
          field: brandLime,
          part: path.contains('maskable') ? 0.66 : 0.82,
        );
      }
      await _symbol('web/splash.png', 400, part: 1, face: Face.asleep);
    });
  });

  testWidgets('App Store pictures', (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader('Zain');
      for (final weight in ['Regular', 'Bold', 'ExtraBold']) {
        final bytes = File('assets/fonts/Zain-$weight.ttf').readAsBytesSync();
        font.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await font.load();
    });
    addTearDown(tester.view.reset);
    for (final (folder, pixels, width) in const [
      ('iphone-6.9', Size(1320, 2868), 390.0),
      ('ipad-13', Size(2064, 2752), 680.0),
    ]) {
      tester.view
        ..physicalSize = pixels
        ..devicePixelRatio = pixels.width / width;
      for (final language in ['en', 'ar']) {
        for (final poster in _posters) {
          final key = GlobalKey();
          await tester.pumpWidget(
            refit(
              RepaintBoundary(
                key: key,
                child: _PosterView(poster, arabic: language == 'ar'),
              ),
              language: language,
            ),
          );
          for (var i = 0; i < 40; i++) {
            await tester.pump(const Duration(milliseconds: 30));
          }
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(
              pixelRatio: tester.view.devicePixelRatio,
            );
            await _save(
              image,
              'store/$folder/$language/${poster.name}.png',
              opaque: true,
            );
            image.dispose();
          });
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
