import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../figure/athlete.dart';
import '../../l10n/app_localizations.dart';
import '../../models/body_measurement.dart';
import '../../providers/fitness_provider.dart';
import '../../services/photo_store.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../recipes/recipe_bits.dart';
import '../today/ask_card.dart';
import '../workout/workout_bits.dart';
import 'photo_camera.dart';

/// The six measures, in the order they are easiest to take.
enum BodyPart {
  // Where the tape goes, in centimetres from the middle and the feet, half of
  // how wide it is there, and the side and height of its number.
  chest(0, 132, 19, 1, 78),
  waist(0, 110, 14.5, 0, 203),
  glutes(0, 92, 18, 1, 190),
  arm(-27, 124, 7, 0, 105),
  thigh(-11, 72, 9, 0, 301),
  calves(11, 37, 7, 1, 320);

  final double x, y, half;
  final int side;
  final double top;

  const BodyPart(this.x, this.y, this.half, this.side, this.top);

  String name(AppLocalizations l) => switch (this) {
    chest => l.chest,
    waist => l.waist,
    glutes => l.glutes,
    arm => l.arm,
    thigh => l.thigh,
    calves => l.calves,
  };

  /// 0 stands for not measured.
  double of(BodyMeasurement body) => switch (this) {
    chest => body.chest,
    waist => body.waist,
    glutes => body.glutes,
    arm => body.arm,
    thigh => body.thigh,
    calves => body.calves,
  };

  BodyMeasurement put(BodyMeasurement body, double cm) => switch (this) {
    chest => body.copyWith(chest: cm),
    waist => body.copyWith(waist: cm),
    glutes => body.copyWith(glutes: cm),
    arm => body.copyWith(arm: cm),
    thigh => body.copyWith(thigh: cm),
    calves => body.copyWith(calves: cm),
  };

  /// Where the wheel starts before the first time.
  double get usual => switch (this) {
    chest => 95,
    waist => 85,
    glutes => 95,
    arm => 32,
    thigh => 55,
    calves => 37,
  };
}

/// Measures on a plain outline, and photos of two days side by side.
class BodyScreen extends StatefulWidget {
  /// Any day of the week to look at and change. This week when null.
  final DateTime? week;

  const BodyScreen({super.key, this.week});

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

typedef _Photo = ({DateTime sunday, BodyMeasurement body, File file});

class _BodyScreenState extends State<BodyScreen> {
  bool _photos = false;
  bool _front = true;
  Directory? _folder;

  /// The weeks that are compared. The first and the last when null.
  DateTime? _before, _after;

  /// Where the line between the two is.
  double _cut = 0.5;

  DateTime get _day => widget.week ?? addDays(DateTime.now(), 0);

  @override
  void initState() {
    super.initState();
    PhotoStore.directory().then((folder) {
      if (mounted) setState(() => _folder = folder);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fitness = context.watch<FitnessProvider>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.calm.field,
        body: InWorld(
          World.calm,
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
                      TopTitle(
                        widget.week == null
                            ? l.body
                            : '${l.body}, ${l.shortMonthDay(sundayOf(_day))}',
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: _pair(
                    (l.measures, !_photos, () => _photos = false),
                    (l.photos, _photos, () => _photos = true),
                  ),
                ),
                Expanded(
                  child: _photos ? _compare(l, fitness) : _tape(l, fitness),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Foot(World.calm, [
          Expanded(
            child: _photos
                ? BigButton(l.takePhoto, onPressed: () => _add(l, fitness))
                : BigButton(
                    l.measureAll,
                    onPressed: () => _measureAll(l, fitness),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _pair(
    (String, bool, VoidCallback) a,
    (String, bool, VoidCallback) b,
  ) => Row(
    children: [
      for (final (i, (label, selected, pick)) in [a, b].indexed) ...[
        if (i > 0) const SizedBox(width: 3),
        Expanded(
          child: Choice(
            label: label,
            selected: selected,
            onTap: () => setState(pick),
          ),
        ),
      ],
    ],
  );

  // ── Measures ──

  /// The last value up to this week, and the one before it.
  (double?, double?) _values(FitnessProvider fitness, BodyPart part) {
    final sunday = sundayOf(_day);
    final values = [
      for (final (start, body) in fitness.bodies)
        if (!start.isAfter(sunday) && part.of(body) > 0) part.of(body),
    ];
    return (
      values.lastOrNull,
      values.length < 2 ? null : values[values.length - 2],
    );
  }

  Widget _tape(AppLocalizations l, FitnessProvider fitness) => Column(
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            child: SizedBox(
              width: 390,
              height: 470,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _TapePainter(World.calm, mirror: l.isArabic),
                      ),
                    ),
                    for (final part in BodyPart.values)
                      PositionedDirectional(
                        top: part.top - 24,
                        start: part.side == 0 ? 12 : null,
                        end: part.side == 1 ? 12 : null,
                        width: 100,
                        child: _number(l, fitness, part),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
        child: Text(
          l.inCm,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, height: 1.25),
        ),
      ),
    ],
  );

  Widget _number(AppLocalizations l, FitnessProvider fitness, BodyPart part) {
    final (now, before) = _values(fitness, part);
    final change = now == null || before == null
        ? null
        : signed(lengthShown(now - before), decimals: 1);
    final name = part.name(l);
    return Pressable(
      radius: 16,
      label: l.listed([
        name,
        now == null ? l.notLogged : '${lengthOf(now)} ${l.cm}',
        ?change,
      ]),
      onTap: () => _measure(l, fitness, part),
      child: Column(
        crossAxisAlignment: part.side == 0
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Text(name, style: const TextStyle(fontSize: 18, height: 1.2)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              now == null ? '–' : lengthOf(now),
              style: const TextStyle(
                fontSize: 38,
                height: 1,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(change ?? '', style: const TextStyle(fontSize: 17, height: 1.2)),
        ],
      ),
    );
  }

  Future<double?> _ask(
    AppLocalizations l,
    FitnessProvider fitness,
    BodyPart part, {
    String? button,
  }) async {
    final shown = await askWheel(
      context,
      title: part.name(l),
      unit: l.cm,
      min: usUnits ? 6 : 15,
      max: usUnits ? 80 : 200,
      step: usUnits ? 0.25 : 0.5,
      every: usUnits ? 4 : 10,
      value: lengthShown(_values(fitness, part).$1 ?? part.usual),
      button: button,
    );
    return shown == null ? null : lengthStored(shown);
  }

  Future<void> _measure(
    AppLocalizations l,
    FitnessProvider fitness,
    BodyPart part,
  ) async {
    final cm = await _ask(l, fitness, part);
    if (cm == null) return;
    final was = await fitness.bodyOf(_day);
    await fitness.saveBody(part.put(was, cm));
    if (!mounted) return;
    showMessage(
      context,
      l.saved('${part.name(l)} ${lengthOf(cm)} ${l.cm}'),
      onUndo: () => fitness.saveBody(was),
    );
  }

  Future<void> _measureAll(AppLocalizations l, FitnessProvider fitness) async {
    final was = await fitness.bodyOf(_day);
    var body = was;
    for (final (i, part) in BodyPart.values.indexed) {
      if (!mounted) return;
      final next = BodyPart.values.elementAtOrNull(i + 1);
      final cm = await _ask(
        l,
        fitness,
        part,
        button: next == null ? null : l.nextPart(next.name(l)),
      );
      if (cm == null) break;
      body = part.put(body, cm);
      await fitness.saveBody(body);
    }
    if (!mounted || identical(body, was)) return;
    showMessage(
      context,
      body.calves > 0 && body.calves != was.calves
          ? l.allSixSaved
          : l.saved(l.measures),
      onUndo: () => fitness.saveBody(was),
    );
  }

  // ── Photos ──

  /// Those of one side, oldest first.
  List<_Photo> _shots(FitnessProvider fitness) {
    final folder = _folder;
    if (folder == null) return const [];
    return [
      for (final (sunday, body) in fitness.bodies)
        if ((_front ? body.frontPhotoPath : body.backPhotoPath)
            case final stored?)
          if (PhotoStore.resolve(folder, stored) case final file
              when file.existsSync())
            (sunday: sunday, body: body, file: file),
    ];
  }

  Widget _compare(AppLocalizations l, FitnessProvider fitness) {
    final shots = _shots(fitness);
    _Photo? on(DateTime? sunday) =>
        shots.where((s) => s.sunday == sunday).firstOrNull;
    final after = on(_after) ?? shots.lastOrNull;
    final before = shots.length < 2 ? null : on(_before) ?? shots.first;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _pair(
            (l.front, _front, () => _side(true)),
            (l.back, !_front, () => _side(false)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: after == null
                ? Column(
                    children: [
                      const Spacer(),
                      const ObjectArt('camera', size: 120),
                      const SizedBox(height: 16),
                      Flexible(
                        flex: 3,
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.2,
                          child: FittedWords(
                            title: l.noPhotosYet,
                            note: l.noPhotosNote,
                            size: 40,
                            arabic: l.isArabic,
                          ),
                        ),
                      ),
                      const Spacer(),
                    ],
                  )
                : _two(l, before, after),
          ),
          if (after != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                for (final (i, (shot, pick)) in [
                  if (before != null) (before, (DateTime d) => _before = d),
                  (after, (DateTime d) => _after = d),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: BigButton(
                      _name(l, shot.sunday),
                      small: true,
                      quiet: true,
                      onPressed: () => _pickDay(l, fitness, pick),
                    ),
                  ),
                ],
              ],
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon('lock', size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l.onlyHere,
                    style: const TextStyle(fontSize: 17, height: 1.25),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _side(bool front) {
    _front = front;
    _before = _after = null;
  }

  /// Photos belong to a week, which goes by its first day.
  String _name(AppLocalizations l, DateTime sunday) =>
      isSameDay(sunday, sundayOf(DateTime.now()))
      ? l.thisWeek
      : sunday.year == DateTime.now().year
      ? l.shortMonthDay(sunday)
      : '${l.shortMonthDay(sunday)} ${sunday.year}';

  Widget _image(AppLocalizations l, _Photo shot) => Image.file(
    shot.file,
    fit: BoxFit.cover,
    semanticLabel: l.listed([_front ? l.front : l.back, _name(l, shot.sunday)]),
  );

  Widget _two(AppLocalizations l, _Photo? before, _Photo after) => ClipRRect(
    borderRadius: BorderRadius.circular(26),
    child: before == null
        ? SizedBox.expand(child: _image(l, after))
        : LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              void move(double x) => setState(
                () => _cut = ((l.isArabic ? w - x : x) / w).clamp(0.04, 0.96),
              );
              return Semantics(
                slider: true,
                label: l.comparePhotos,
                value: '${(_cut * 100).round()}%',
                increasedValue: '${(min(0.96, _cut + 0.1) * 100).round()}%',
                decreasedValue: '${(max(0.04, _cut - 0.1) * 100).round()}%',
                onIncrease: () => setState(() => _cut = min(0.96, _cut + 0.1)),
                onDecrease: () => setState(() => _cut = max(0.04, _cut - 0.1)),
                child: GestureDetector(
                  onTapDown: (d) => move(d.localPosition.dx),
                  onHorizontalDragUpdate: (d) => move(d.localPosition.dx),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _image(l, before),
                      ClipRect(
                        clipper: _Cut(_cut, mirror: l.isArabic),
                        child: _image(l, after),
                      ),
                      PositionedDirectional(
                        start: w * _cut - 24,
                        width: 48,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(width: 6, color: World.calm.field),
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: World.calm.field,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppIcon('back', size: 18),
                                      AppIcon('chevron', size: 18),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
  );

  Future<void> _pickDay(
    AppLocalizations l,
    FitnessProvider fitness,
    void Function(DateTime) pick,
  ) async {
    final shots = _shots(fitness).reversed.toList();
    final (chosen, delete) =
        await showSheet<(_Photo, bool)>(
          context,
          Builder(
            builder: (sheet) => Panel.rows(
              children: [
                for (final shot in shots)
                  ItemRow(
                    picture: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 54,
                        height: 72,
                        child: _image(l, shot),
                      ),
                    ),
                    title: _name(l, shot.sunday),
                    trailing: TopIcon(
                      'trash',
                      '${l.delete}, ${_name(l, shot.sunday)}',
                      () => Navigator.pop(sheet, (shot, true)),
                    ),
                    onTap: () => Navigator.pop(sheet, (shot, false)),
                  ),
              ],
            ),
          ),
          title: l.whichPhoto,
          world: World.calm,
        ) ??
        (null, false);
    if (chosen == null || !mounted) return;
    if (!delete) return setState(() => pick(chosen.sunday));
    await fitness.saveBody(_withPhoto(chosen.body, null));
    if (!mounted) return;
    showMessage(
      context,
      l.photoRemoved,
      onUndo: () => fitness.saveBody(chosen.body),
    );
  }

  BodyMeasurement _withPhoto(BodyMeasurement body, String? name) =>
      BodyMeasurement.fromMap({
        ...body.toMap(),
        _front ? 'front_photo_path' : 'back_photo_path': name,
      });

  Future<void> _add(AppLocalizations l, FitnessProvider fitness) async {
    final source = await showSheet<ImageSource>(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text(
                l.photoNote,
                style: const TextStyle(fontSize: 19, height: 1.3),
              ),
            ),
            BigButton(
              l.takePhoto,
              onPressed: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            const SizedBox(height: 6),
            BigButton(
              l.choosePhoto,
              quiet: true,
              onPressed: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
      title: _front ? l.front : l.back,
      world: World.calm,
    );
    if (source == null) return;
    try {
      if (!mounted) return;
      final path = source == ImageSource.camera
          ? await Navigator.push(
              context,
              MaterialPageRoute<String>(
                fullscreenDialog: true,
                builder: (_) => PhotoCamera(
                  front: _front,
                  last: _shots(fitness).lastOrNull?.file,
                ),
              ),
            )
          : (await ImagePicker().pickImage(
              source: source,
              maxWidth: 1200,
              requestFullMetadata: false,
            ))?.path;
      if (path == null) return;
      final was = await fitness.bodyOf(_day);
      final name =
          '${was.weekId}_${_front ? 'front' : 'back'}_'
          '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final folder = await PhotoStore.directory();
      await File(path).copy(PhotoStore.resolve(folder, name).path);
      if (source == ImageSource.camera) File(path).delete().ignore();
      await fitness.saveBody(_withPhoto(was, name));
      if (!mounted) return;
      setState(() => _after = null);
      showMessage(context, l.photoKept, onUndo: () => fitness.saveBody(was));
    } catch (_) {
      // No permission, no camera, or a file that isn't a picture.
      if (mounted) showMessage(context, l.photoFailed);
    }
  }
}

/// Shows what lies after the line.
class _Cut extends CustomClipper<Rect> {
  final double at;
  final bool mirror;

  const _Cut(this.at, {required this.mirror});

  @override
  Rect getClip(Size size) => mirror
      ? Rect.fromLTRB(0, 0, size.width * (1 - at), size.height)
      : Rect.fromLTRB(size.width * at, 0, size.width, size.height);

  @override
  bool shouldReclip(_Cut old) => old.at != at || old.mirror != mirror;
}

/// The outline with a tape around each part, and a line to its number.
class _TapePainter extends CustomPainter {
  final World world;
  final bool mirror;

  const _TapePainter(this.world, {required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    const k = 2.5, middle = 195.0, feet = 462.0;
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas
      ..save()
      ..translate(
        middle - Anatomy.size.width / 2 * k,
        feet - Anatomy.size.height * k,
      )
      ..scale(k);
    final skin = Paint()..color = world.deeper;
    for (final path in Anatomy.front.body) {
      canvas.drawPath(path, skin);
    }
    canvas.restore();
    final tape = Paint()
      ..color = const Color(0xFFA82F60)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 9;
    final line = Paint()
      ..color = world.ink
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;
    for (final part in BodyPart.values) {
      final x = middle + part.x * k, y = feet - part.y * k, w = part.half * k;
      canvas
        ..drawPath(
          Path()
            ..moveTo(x - w, y)
            ..quadraticBezierTo(x, y + 9, x + w, y),
          tape,
        )
        ..drawLine(
          Offset(part.side == 1 ? x + w + 5 : x - w - 5, y),
          Offset(part.side == 1 ? size.width - 104 : 104, part.top + 16),
          line,
        );
    }
  }

  @override
  bool shouldRepaint(_TapePainter old) =>
      old.world != world || old.mirror != mirror;
}
