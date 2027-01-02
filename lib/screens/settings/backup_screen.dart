import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/backup_codec.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/pet_service.dart';
import '../../services/usage.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_scene.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

/// The day a file was last put somewhere.
const lastCopyKey = 'last_backup';

/// Everything goes into a box in front of him, and out of the app as a file.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseService();
  final _pet = Pet(x: 190, y: 336, scale: 0.92, instead: null);

  /// 0 is the open box with everything around it, 1 the closed one.
  late final _pack = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );

  File? _file;
  bool _busy = false;

  /// What was here before the last restore, when there was one.
  File? _before;

  @override
  void initState() {
    super.initState();
    Usage.instance.count(Used.backup);
    _findBefore();
  }

  @override
  void dispose() {
    _pack.dispose();
    _pet.dispose();
    super.dispose();
  }

  Future<void> _findBefore() async {
    try {
      final file = await _db.beforeRestore();
      final there = await file.exists();
      if (mounted) setState(() => _before = there ? file : null);
    } catch (e) {
      debugPrint('No earlier copy: $e');
    }
  }

  // ── Out ──

  Future<void> _make() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final calm = MediaQuery.disableAnimationsOf(context);
    final packed = calm ? null : _pack.forward();
    try {
      final file = await _db.exportToFile();
      await packed;
      if (!mounted) return;
      _pack.value = 1;
      HapticFeedback.mediumImpact();
      _pet.act(PetAct.nod);
      setState(() => _file = file);
    } catch (e) {
      if (!mounted) return;
      _pack.value = 0;
      showMessage(context, l.exportFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send(File file) async {
    final l = AppLocalizations.of(context);
    final box = context.findRenderObject() as RenderBox;
    try {
      final result = await Share.shareXFiles(
        [XFile(file.path)],
        // An iPad hangs its share sheet on something.
        sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
      );
      if (result.status == ShareResultStatus.dismissed) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(lastCopyKey, dateKey(DateTime.now()));
    } catch (e) {
      if (mounted) showMessage(context, l.exportFailed('$e'));
    }
  }

  void _again() {
    setState(() => _file = null);
    _pack.reverse();
  }

  // ── In ──

  Future<void> _bring() async {
    final l = AppLocalizations.of(context);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
      );
      final path = picked?.files.single.path;
      if (path == null || !mounted) return;
      await _replace(File(path));
    } catch (e) {
      if (mounted) showMessage(context, l.importFailed(_reason(e)));
    }
  }

  String _reason(Object e) => e is BackupFormatException ? e.message : '$e';

  /// Shows both sides first, then puts [file] in the place of what is here.
  Future<void> _replace(File file) async {
    final l = AppLocalizations.of(context);
    try {
      final theirs = await _db.readBackup(file);
      ParsedBackup? mine;
      try {
        mine = await _db.contents();
      } catch (e) {
        // Something here can't be read. That is a reason to go on, not to stop.
        debugPrint('This phone could not be compared: $e');
      }
      if (!mounted) return;
      final yes = await showSheet<bool>(
        context,
        _Compare(theirs: theirs, mine: mine),
        title: l.bringOneBack,
        world: World.wine,
      );
      if (yes != true || !mounted) return;
      await _swap(file, undo: true);
    } catch (e) {
      if (mounted) showMessage(context, l.importFailed(_reason(e)));
    }
  }

  Future<void> _swap(File file, {required bool undo}) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await _db.replaceWith(file);
      // Restored photos can reuse the names of ones already shown.
      PaintingBinding.instance.imageCache.clear();
      await FastingService.instance.load();
      if (!mounted) return;
      await Future.wait([
        context.read<HabitProvider>().initialize(),
        context.read<FitnessProvider>().initialize(),
        context.read<WaterProvider>().initialize(),
        context.read<FoodProvider>().load(),
        context.read<WorkoutProvider>().load(),
        context.read<FitnessProvider>().loadHealthWorkouts(),
        context.read<RecipeProvider>().load(),
      ]);
      await _findBefore();
      if (!mounted) return;
      _pet.act(PetAct.cheer);
      final before = _before;
      showMessage(
        context,
        l.broughtBack,
        onUndo: !undo || before == null
            ? null
            : () => _swap(before, undo: false),
      );
    } catch (e) {
      if (mounted) showMessage(context, l.importFailed(_reason(e)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ── Looks ──

  static String _size(File file) {
    final bytes = file.lengthSync();
    return bytes < 1 << 20
        ? '${max(1, (bytes / 1024).round())} KB'
        : '${formatNumber(bytes / (1 << 20), decimals: 1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final file = _file;
    const world = World.calm;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        bottomNavigationBar: ColoredBox(
          color: world.deep,
          child: InWorld(
            world,
            paint: false,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BigButton(
                    _busy
                        ? l.makingFile
                        : file == null
                        ? l.makeTheFile
                        : l.saveItSomewhere,
                    onPressed: _busy
                        ? null
                        : file == null
                        ? _make
                        : () => _send(file),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (file != null) ...[
                        Expanded(
                          child: BigButton(
                            l.startOver,
                            quiet: true,
                            small: true,
                            color: world.field,
                            onPressed: _busy ? null : _again,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: BigButton(
                          l.bringOneBack,
                          quiet: true,
                          small: true,
                          color: world.field,
                          onPressed: _busy ? null : _bring,
                        ),
                      ),
                    ],
                  ),
                  if (_before case final before? when file == null) ...[
                    const SizedBox(height: 8),
                    BigButton(
                      l.goBackBefore,
                      quiet: true,
                      small: true,
                      color: world.deep,
                      onPressed: _busy ? null : () => _replace(before),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        body: InWorld(
          world,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      TopIcon(
                        'back',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      TopTitle(l.backup),
                    ],
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                        sliver: SliverToBoxAdapter(
                          child: Semantics(
                            liveRegion: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  file == null
                                      ? l.everythingInOneFile
                                      : l.itIsAllInHere,
                                  textScaler: MediaQuery.textScalerOf(
                                    context,
                                  ).clamp(maxScaleFactor: 1.2),
                                  style: askStyle(l, 42),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  file == null
                                      ? l.everythingNote
                                      : l.fileNote(_size(file)),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Stack(
                          children: [
                            const SizedBox(height: 220),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: HabitGround(
                                  world,
                                  64,
                                  mirror:
                                      Directionality.of(context) ==
                                      TextDirection.rtl,
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: FittedBox(
                                alignment: Alignment.bottomCenter,
                                child: SizedBox(
                                  width: 390,
                                  height: 390,
                                  child: _Packing(_pack, _pet),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The things around him fly into the box, and its lid comes down.
class _Packing extends StatelessWidget {
  final AnimationController pack;
  final Pet pet;

  const _Packing(this.pack, this.pet);

  static const _things = [
    ('glass', 60.0, 96.0),
    ('kabsa', 148.0, 44.0),
    ('dumbbell', 252.0, 52.0),
    ('bookOpen', 336.0, 104.0),
    ('scales', 46.0, 196.0),
    ('camera', 348.0, 206.0),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = context.watch<PetService>().mode == PetMode.off
        ? l.backup
        : petName(context);
    return AnimatedBuilder(
      animation: pack,
      child: PetView(pet),
      builder: (context, him) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: him!),
          const Positioned.fill(child: CustomPaint(painter: _BoxPainter(0, 0))),
          for (final (i, (art, x, y)) in _things.indexed) _thing(i, art, x, y),
          Positioned.fill(
            child: CustomPaint(
              painter: _BoxPainter(
                1,
                const Interval(
                  0.84,
                  1,
                  curve: Curves.easeOutCubic,
                ).transform(pack.value),
              ),
            ),
          ),
          Positioned(
            left: 148,
            top: 300,
            width: 88,
            height: 40,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2A1A14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thing(int i, String art, double x, double y) {
    final start = i * 0.07;
    final t = Interval(
      start,
      start + 0.46,
      curve: Curves.easeInOut,
    ).transform(pack.value);
    // Up a little first, then down into the box.
    final dx = (196 - x) * t;
    final dy = (290 - y) * t * t - 130 * t * (1 - t);
    return Positioned(
      left: x - 42,
      top: y - 42,
      child: Opacity(
        opacity: t > 0.96 ? 0 : 1,
        child: Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.scale(
            scale: 1 - 0.6 * t,
            child: ObjectArt(art, size: 84),
          ),
        ),
      ),
    );
  }
}

/// The box in two parts, because things fall between them: 0 is its inside,
/// 1 the front with the lid.
class _BoxPainter extends CustomPainter {
  final int part;
  final double shut;

  const _BoxPainter(this.part, this.shut);

  static const _front = Color(0xFFFF8A4C), _side = Color(0xFFDE6429);

  @override
  void paint(Canvas canvas, Size size) {
    final front = Paint()..color = _front, side = Paint()..color = _side;
    if (part == 0) {
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: const Offset(196, 372),
            width: 236,
            height: 20,
          ),
          Paint()..color = World.calm.shadow,
        )
        ..drawRect(
          const Rect.fromLTRB(112, 262, 280, 284),
          Paint()..color = const Color(0xFF2A1A14),
        );
      return;
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(106, 276)
          ..lineTo(286, 276)
          ..lineTo(278, 360)
          ..quadraticBezierTo(277, 370, 266, 370)
          ..lineTo(126, 370)
          ..quadraticBezierTo(115, 370, 114, 360)
          ..close(),
        front,
      )
      ..drawPath(
        Path()
          ..moveTo(252, 276)
          ..lineTo(286, 276)
          ..lineTo(278, 360)
          ..quadraticBezierTo(277, 370, 266, 370)
          ..lineTo(232, 370)
          ..quadraticBezierTo(250, 340, 252, 276)
          ..close(),
        side,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(140, 298, 104, 44),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFFFFDF6),
      )
      ..save()
      // Off, it leans on the box.
      ..translate(196, 260)
      ..translate(132 * (1 - shut), 50 * (1 - shut))
      ..rotate(74 * pi / 180 * (1 - shut))
      ..translate(-196, -260)
      ..drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTRB(98, 240, 294, 268),
          topLeft: const Radius.circular(10),
          topRight: const Radius.circular(10),
        ),
        front,
      )
      ..drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTRB(98, 262, 294, 280),
          bottomLeft: const Radius.circular(4),
          bottomRight: const Radius.circular(4),
        ),
        side,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_BoxPainter old) => old.shut != shut;
}

/// What comes, what is here, and the one line that matters.
class _Compare extends StatelessWidget {
  final ParsedBackup theirs;

  /// Null when this phone could not be read.
  final ParsedBackup? mine;

  const _Compare({required this.theirs, required this.mine});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final here = mine;
    final lost = here == null ? 0 : here.days.difference(theirs.days).length;
    Widget side(World world, String where, String when, ParsedBackup? of) {
      final start = world == World.calm;
      return Expanded(
        child: InWorld(
          world,
          paint: false,
          child: Container(
            padding: EdgeInsetsDirectional.fromSTEB(
              start ? 18 : 30,
              18,
              14,
              20,
            ),
            decoration: BoxDecoration(
              color: world.field,
              borderRadius: BorderRadiusDirectional.horizontal(
                start: Radius.circular(start ? 30 : 8),
                end: Radius.circular(start ? 8 : 30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(where, style: const TextStyle(fontSize: 17)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    when,
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (of != null)
                  for (final text in [
                    l.daysIn(of.days.length),
                    l.workoutCount(of.workouts),
                    l.photoCount(of.photos.length),
                  ])
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(text, style: const TextStyle(fontSize: 19)),
                    ),
              ],
            ),
          ),
        ),
      );
    }

    final made = theirs.madeAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  side(
                    World.calm,
                    l.inTheFile,
                    made == null ? '–' : l.shortMonthDay(made),
                    theirs,
                  ),
                  const SizedBox(width: 3),
                  side(World.night, l.onThisPhone, l.today, here),
                ],
              ),
            ),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: World.done.field,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: AppIcon('arrow', size: 30, color: World.done.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            l.fileReplaces,
            style: const TextStyle(
              fontSize: 25,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 18),
          child: Text(
            l.fileReplacesNote(lost),
            style: const TextStyle(fontSize: 18, height: 1.35),
          ),
        ),
        BigButton(
          l.replaceWithFile,
          onPressed: () => Navigator.pop(context, true),
        ),
        const SizedBox(height: 8),
        BigButton(
          l.keepWhatIHave,
          quiet: true,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
