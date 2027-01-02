import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/screens/progress/photo_camera.dart';
import 'package:path/path.dart' as p;
import 'app.dart';

class _Camera extends CameraPlatform {
  String photo;
  final List<CameraLensDirection> opened = [];
  bool allowed = true;
  int closed = 0;

  Stream<T> _never<T>() => StreamController<T>().stream;

  _Camera(this.photo);

  @override
  Future<List<CameraDescription>> availableCameras() async => [
    for (final lens in [CameraLensDirection.back, CameraLensDirection.front])
      CameraDescription(
        name: lens.name,
        lensDirection: lens,
        sensorOrientation: 90,
      ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription camera,
    MediaSettings settings,
  ) async {
    if (!allowed) throw CameraException('CameraAccessDenied', 'no');
    expect(settings.enableAudio, false);
    opened.add(camera.lensDirection);
    return opened.length;
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int id) => Stream.value(
    CameraInitializedEvent(
      id,
      1920,
      1080,
      ExposureMode.auto,
      false,
      FocusMode.auto,
      false,
    ),
  );

  @override
  Future<void> initializeCamera(
    int id, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}

  @override
  Stream<CameraErrorEvent> onCameraError(int id) => _never();
  @override
  Stream<CameraClosingEvent> onCameraClosing(int id) => _never();
  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      _never();
  @override
  Widget buildPreview(int id) => const ColoredBox(color: Color(0xFF8899AA));
  @override
  Future<XFile> takePicture(int id) async => XFile(photo);
  @override
  Future<void> dispose(int id) async => closed++;
}

void main() {
  late _Camera camera;
  late File last;

  setUpAll(() async {
    final font = FontLoader('Zain');
    for (final weight in ['Regular', 'Bold', 'ExtraBold']) {
      final bytes = File('assets/fonts/Zain-$weight.ttf').readAsBytesSync();
      font.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await font.load();
  });

  Future<Future<String?>> show(
    WidgetTester tester, {
    bool before = true,
    bool allowed = true,
    String language = 'en',
    Size size = const Size(393, 852),
    double text = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('dibs_camera');
      addTearDown(() => root.deleteSync(recursive: true));
      final recorder = ui.PictureRecorder();
      Canvas(
        recorder,
      ).drawCircle(const Offset(20, 30), 12, Paint()..color = Colors.orange);
      final image = await recorder.endRecording().toImage(60, 80);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      last = File(p.join(root.path, 'last.png'))
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
    camera = _Camera(last.path)..allowed = allowed;
    CameraPlatform.instance = camera;
    await tester.pumpWidget(refit(const Scaffold(), language: language));
    await tester.pump();
    final photo = Navigator.push(
      tester.element(find.byType(Scaffold)),
      MaterialPageRoute<String>(
        builder: (_) => PhotoCamera(front: true, last: before ? last : null),
      ),
    );
    await settle(tester);
    return photo;
  }

  /// Whether the photo from before is turned to lie on a mirrored picture.
  bool turned(WidgetTester tester) =>
      tester
          .widget<Transform>(
            find
                .ancestor(
                  of: find.byType(Image),
                  matching: find.byType(Transform),
                )
                .first,
          )
          .transform
          .storage[0] ==
      -1;

  testWidgets('the photo from before lies on the picture until it is kept', (
    tester,
  ) async {
    final photo = await show(tester);
    camera.photo = last.copySync('${last.path}.jpg').path;
    expect(camera.opened, [CameraLensDirection.front]);
    expect(turned(tester), true);

    await tester.tap(find.bySemanticsLabel('The other camera'));
    await settle(tester);
    expect(camera.opened.last, CameraLensDirection.back);
    expect(camera.closed, 1);
    expect(turned(tester), false);

    await tester.tap(find.bySemanticsLabel('Guide'));
    await tester.pump();
    expect(find.byType(Image), findsNothing);

    // Ten seconds to step back, and it can be stopped.
    await tester.tap(find.bySemanticsLabel('Take a photo'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('7'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pump(const Duration(seconds: 12));
    expect(find.text('Keep it'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Take a photo'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
    // One that is not kept doesn't stay on the phone.
    await tester.tap(find.text('Again'));
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 1)));
    await tester.pump();
    expect(File(camera.photo).existsSync(), false);
    camera.photo = last.path;
    await tester.tap(find.bySemanticsLabel('Wait 10 seconds'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Take a photo'));
    await settle(tester);
    await tester.tap(find.text('Keep it'));
    await settle(tester);
    expect(await photo, last.path);
    expect(camera.closed, 2);
  });

  testWidgets('without the camera it says what to do', (tester) async {
    await show(tester, allowed: false);
    expect(find.textContaining('Allow them in Settings'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Take a photo'));
    await tester.pump(const Duration(seconds: 11));
    expect(find.text('Keep it'), findsNothing);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('it fits a small phone with large text, $language', (
      tester,
    ) async {
      await show(
        tester,
        before: false,
        language: language,
        size: const Size(320, 568),
        text: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
