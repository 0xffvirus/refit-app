import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../art/drawing.dart';
import '../../figure/athlete.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

/// Takes a progress photo with [last], the one before it, laid over the
/// picture, so that both are taken from the same spot. Without one there is an
/// outline to stand in. Gives back the path of the photo.
class PhotoCamera extends StatefulWidget {
  final bool front;
  final File? last;

  const PhotoCamera({super.key, required this.front, this.last});

  @override
  State<PhotoCamera> createState() => _PhotoCameraState();
}

class _PhotoCameraState extends State<PhotoCamera> with WidgetsBindingObserver {
  /// Long enough to put the phone down and step back.
  static const _waits = [0, 3, 10];

  List<CameraDescription> _cameras = const [];
  CameraController? _camera;
  bool _failed = false;

  /// The screen is seen from where one stands, with the phone propped up.
  var _lens = CameraLensDirection.front;
  int _wait = 10;
  bool _guide = true;

  Timer? _clock;
  int _left = 0;
  bool _taking = false;
  String? _taken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _camera?.dispose();
    _drop();
    super.dispose();
  }

  /// Another app may need the camera while this one is away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _stopClock();
      _camera?.dispose();
      setState(() => _camera = null);
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _start();
    }
  }

  Future<void> _start() async {
    CameraController? camera;
    try {
      if (_cameras.isEmpty) _cameras = await availableCameras();
      camera = CameraController(
        _cameras.firstWhere(
          (c) => c.lensDirection == _lens,
          orElse: () => _cameras.first,
        ),
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      await camera.initialize();
      if (!mounted) return await camera.dispose();
      final old = _camera;
      setState(() {
        _camera = camera;
        _lens = camera!.description.lensDirection;
        _failed = false;
      });
      await old?.dispose();
    } catch (e) {
      debugPrint('No camera: $e');
      unawaited(camera?.dispose());
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _turn() async {
    _stopClock();
    _lens = _lens == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    final old = _camera;
    setState(() => _camera = null);
    await old?.dispose();
    await _start();
  }

  /// A photo that is not kept doesn't stay on the phone.
  void _drop() {
    if (_taken case final path?) File(path).delete().ignore();
    _taken = null;
  }

  void _stopClock() {
    _clock?.cancel();
    if (_left > 0 && mounted) setState(() => _left = 0);
  }

  void _press() {
    HapticFeedback.mediumImpact();
    if (_left > 0) return _stopClock();
    if (_wait == 0) {
      _take();
      return;
    }
    setState(() => _left = _wait);
    _clock = Timer.periodic(const Duration(seconds: 1), (clock) {
      setState(() => _left--);
      SystemSound.play(SystemSoundType.click);
      if (_left > 0) return;
      clock.cancel();
      _take();
    });
  }

  Future<void> _take() async {
    final camera = _camera;
    if (camera == null || _taking) return;
    setState(() => _taking = true);
    try {
      final photo = await camera.takePicture();
      HapticFeedback.heavyImpact();
      _taken = photo.path;
      mounted ? setState(() {}) : _drop();
    } catch (e) {
      debugPrint('No photo: $e');
      if (mounted) {
        showMessage(context, AppLocalizations.of(context).photoFailed);
      }
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  // ── Looks ──

  /// The picture of a front camera is mirrored on the screen, and the photo it
  /// takes is not. So the photo is turned to lie on the picture.
  Widget _over({required bool mirror}) => IgnorePointer(
    child: switch (widget.last) {
      final last? => Opacity(
        opacity: 0.42,
        child: Transform.flip(
          flipX: mirror,
          child: Image.file(
            last,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
      null => CustomPaint(painter: _Outline(front: widget.front)),
    },
  );

  Widget _picture(AppLocalizations l) {
    final camera = _camera;
    if (_taken case final taken?) {
      return Image.file(File(taken), fit: BoxFit.cover);
    }
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l.photoFailed,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, height: 1.3),
          ),
        ),
      );
    }
    final size = camera?.value.previewSize;
    if (camera == null || size == null) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      // It is told lying on its side.
      child: SizedBox(
        width: size.shortestSide,
        height: size.longestSide,
        child: CameraPreview(camera),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const world = World.night;
    final taken = _taken;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: world.field,
        body: InWorld(
          world,
          child: SafeArea(
            minimum: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      TopIcon(
                        'close',
                        MaterialLocalizations.of(context).closeButtonTooltip,
                        () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      TopTitle(widget.front ? l.front : l.back),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: ColoredBox(
                        color: world.deep,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _picture(l),
                            if (_guide && !_failed)
                              _over(
                                mirror:
                                    taken == null &&
                                    _lens == CameraLensDirection.front,
                              ),
                            if (_left > 0)
                              Center(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    '$_left',
                                    textScaler: TextScaler.noScaling,
                                    style: const TextStyle(
                                      fontSize: 220,
                                      height: 1,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Text(
                    widget.last == null ? l.standInOutline : l.standAsBefore,
                    textAlign: TextAlign.center,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.2),
                    style: const TextStyle(fontSize: 19, height: 1.25),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: taken == null ? _buttons(l) : _answer(l, taken),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _answer(AppLocalizations l, String taken) => Row(
    children: [
      BigButton(l.again, quiet: true, onPressed: () => setState(_drop)),
      const SizedBox(width: 6),
      Expanded(
        child: BigButton(
          l.keepIt,
          onPressed: () {
            _taken = null; // the screen before this one has it now
            Navigator.pop(context, taken);
          },
        ),
      ),
    ],
  );

  Widget _buttons(AppLocalizations l) {
    const world = World.night;
    Widget round(Widget child, String label, VoidCallback onTap, {bool? on}) =>
        Pressable(
          label: label,
          selected: on,
          radius: 18,
          onTap: onTap,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: on == true ? world.ink : world.deep,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(child: child),
          ),
        );
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              round(
                Text(
                  '$_wait',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                l.waitSeconds(_wait),
                () {
                  _stopClock();
                  setState(
                    () => _wait =
                        _waits[(_waits.indexOf(_wait) + 1) % _waits.length],
                  );
                },
              ),
              const Flexible(child: SizedBox(width: 8)),
              round(
                AppIcon(
                  'person',
                  size: 26,
                  color: _guide ? world.field : world.ink,
                ),
                l.guide,
                () => setState(() => _guide = !_guide),
                on: _guide,
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Pressable(
          label: _left > 0 ? l.stop : l.takePhoto,
          radius: 42,
          onTap: _camera == null || _taking ? null : _press,
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: world.ink, width: 4),
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: EdgeInsets.all(_left > 0 ? 14 : 0),
              decoration: BoxDecoration(
                color: World.done.field,
                borderRadius: BorderRadius.circular(_left > 0 ? 10 : 40),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: round(const AppIcon('undo', size: 24), l.otherCamera, _turn),
          ),
        ),
      ],
    );
  }
}

/// Where to stand for the first photo.
class _Outline extends CustomPainter {
  final bool front;

  const _Outline({required this.front});

  @override
  void paint(Canvas canvas, Size size) {
    final body = front ? Anatomy.front : Anatomy.back;
    final k = (size.height * 0.9 / Anatomy.size.height).clamp(
      0.0,
      size.width * 0.96 / Anatomy.size.width,
    );
    canvas
      ..translate(
        size.width / 2 - Anatomy.size.width / 2 * k,
        (size.height - Anatomy.size.height * k) / 2,
      )
      ..scale(k);
    final all = body.body.reduce(
      (a, b) => Path.combine(PathOperation.union, a, b),
    );
    canvas.drawPath(
      all,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 3 / k,
    );
  }

  @override
  bool shouldRepaint(_Outline old) => old.front != front;
}
