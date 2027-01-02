import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../art/brand.dart';
import '../../art/drawing.dart';
import '../../figure/figure.dart';
import '../../l10n/app_localizations.dart';
import '../../models/card_look.dart';
import '../../models/workout.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/workout_provider.dart';
import '../../services/pet_service.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import 'workout_bits.dart';

/// Pink shows on lime, where the lit colour of other screens would not.
const litOnLime = Color(0xFFFF6FA3);

/// Makes the picture of a workout that goes to friends or a story.
class ShareScreen extends StatefulWidget {
  final Workout workout;

  const ShareScreen(this.workout, {super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _card = GlobalKey();
  CardLook _look = const CardLook();
  Uint8List? _photo;

  @override
  void initState() {
    super.initState();
    CardLook.load().then((look) {
      if (mounted) setState(() => _look = look);
    });
  }

  void _set(CardLook look) {
    HapticFeedback.selectionClick();
    setState(() => _look = look);
    look.save();
  }

  Future<void> _pick() async {
    final l = AppLocalizations.of(context);
    final source = await showSheet<ImageSource>(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
      title: l.cardArt(CardArt.photo),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        requestFullMetadata: false,
      );
      final bytes = await file?.readAsBytes();
      if (bytes == null || !mounted) return;
      // What can't be shown must not end up as an empty card.
      Object? wrong;
      await precacheImage(
        MemoryImage(bytes),
        context,
        onError: (e, _) => wrong = e,
      );
      if (wrong != null) throw wrong!;
      if (!mounted) return;
      _photo = bytes;
      _set(_look.copyWith(art: CardArt.photo));
    } catch (e) {
      debugPrint('Card photo: $e');
      if (mounted) showMessage(context, l.photoFailed);
    }
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    // An iPad shows the choices beside what was tapped.
    final box = context.findRenderObject()! as RenderBox;
    final from = box.localToGlobal(Offset.zero) & box.size;
    try {
      final card =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // 1080 wide, which is what stories and posts are.
      final image = await card.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await Share.shareXFiles([
        XFile.fromData(
          bytes!.buffer.asUint8List(),
          mimeType: 'image/png',
          name: 'workout.png',
        ),
      ], sharePositionOrigin: from);
    } catch (e) {
      debugPrint('Share: $e');
      if (mounted) showMessage(context, l.shareFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final withPet = context.watch<PetService>().mode == PetMode.full;
    final facts = CardFacts.of(provider, widget.workout);
    final look = _look.art == CardArt.pet && !withPet
        ? _look.copyWith(art: CardArt.muscles)
        : _look;
    final parts = [
      if (facts.volume > 0) CardPart.weight,
      CardPart.time,
      CardPart.sets,
      if (facts.records > 0) CardPart.records,
      CardPart.date,
    ];
    return Scaffold(
      bottomNavigationBar: Foot(World.night, [
        Expanded(child: BigButton(l.share, onPressed: _send)),
      ]),
      body: SafeArea(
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
                    () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: 4),
                  TopTitle(l.yourCard),
                ],
              ),
            ),
            // It stays in sight while the choices below it are scrolled.
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.44,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: FittedBox(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: RepaintBoundary(
                      key: _card,
                      child: WorkoutCard(facts, look, photo: _photo),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  _colors(l, look),
                  const SizedBox(height: 14),
                  for (final row in [
                    CardArt.values.sublist(0, 3),
                    CardArt.values.sublist(3),
                  ]) ...[
                    _choices([
                      for (final art in row)
                        if (art != CardArt.pet || withPet)
                          Choice(
                            label: art == CardArt.pet
                                ? petName(context)
                                : l.cardArt(art),
                            selected: art == look.art,
                            onTap: () => art == CardArt.photo
                                ? _pick()
                                : _set(look.copyWith(art: art)),
                          ),
                    ]),
                    const SizedBox(height: 6),
                  ],
                  const SizedBox(height: 8),
                  _choices([
                    for (final shape in CardShape.values)
                      Choice(
                        label: l.cardShape(shape),
                        selected: shape == look.shape,
                        onTap: () => _set(look.copyWith(shape: shape)),
                      ),
                  ]),
                  SectionLabel(l.onTheCard),
                  Panel.rows(
                    children: [
                      for (final part in parts)
                        ToggleRow(
                          l.cardPart(part),
                          value: !look.hidden.contains(part),
                          onChanged: (on) => _set(
                            look.copyWith(
                              hidden: on
                                  ? look.hidden.difference({part})
                                  : {...look.hidden, part},
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _choices(List<Widget> choices) => Row(
    children: [
      for (final (i, choice) in choices.indexed) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(child: choice),
      ],
    ],
  );

  Widget _colors(AppLocalizations l, CardLook look) => Row(
    children: [
      for (final (i, MapEntry(:key, :value)) in cardWorlds.entries.indexed) ...[
        if (i > 0) const SizedBox(width: 3),
        Expanded(
          child: Pressable(
            label: '${l.color}: ${l.colorName(key)}',
            selected: key == look.color,
            radius: 8,
            onTap: () => _set(look.copyWith(color: key)),
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                // Black would not be seen on the black of the screen.
                color: value == World.night ? value.deeper : value.field,
                borderRadius: BorderRadiusDirectional.horizontal(
                  start: Radius.circular(i == 0 ? 24 : 8),
                  end: Radius.circular(i == cardWorlds.length - 1 ? 24 : 8),
                ),
              ),
              child: key == look.color
                  ? Center(child: AppIcon('check', size: 24, color: value.ink))
                  : null,
            ),
          ),
        ),
      ],
    ],
  );
}

/// What a workout has to tell.
class CardFacts {
  final Workout workout;
  final double volume;
  final int minutes, sets, records;

  /// The best set of each exercise, and how many there were, in the order of
  /// the workout.
  final List<(WorkoutSet, int)> lifts;

  const CardFacts._(
    this.workout, {
    required this.volume,
    required this.minutes,
    required this.sets,
    required this.records,
    required this.lifts,
  });

  factory CardFacts.of(WorkoutProvider provider, Workout workout) {
    final sets = provider.setsOf(workout.id);
    return CardFacts._(
      workout,
      volume: provider.volumeOf(workout.id),
      minutes: provider.minutesOf(workout),
      sets: sets.length,
      records: {
        for (final s in sets)
          if (provider.isRecord(s)) s.exercise,
      }.length,
      lifts: [
        for (final key in {for (final s in sets) s.exercise})
          _best(sets.where((s) => s.exercise == key).toList()),
      ],
    );
  }

  static (WorkoutSet, int) _best(List<WorkoutSet> sets) => (
    sets.reduce(
      (a, b) => b.weight > a.weight || b.weight == a.weight && b.reps > a.reps
          ? b
          : a,
    ),
    sets.length,
  );

  /// The one to draw: the heaviest, or the first when nothing was held.
  WorkoutSet? get top => lifts.isEmpty
      ? null
      : lifts.map((l) => l.$1).reduce((a, b) => b.weight > a.weight ? b : a);
}

/// The card itself, 360 wide whatever the phone is.
class WorkoutCard extends StatelessWidget {
  final CardFacts facts;
  final CardLook look;
  final Uint8List? photo;

  const WorkoutCard(this.facts, this.look, {super.key, this.photo});

  bool _has(CardPart part) => !look.hidden.contains(part);
  bool get _heavy => _has(CardPart.weight) && facts.volume > 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final numbers = [
      if (_heavy) (formatNumber(massShown(facts.volume)), l.kg),
      if (_has(CardPart.time))
        (formatNumber(facts.minutes), l.minutesWord(facts.minutes)),
      if (_has(CardPart.sets)) ('${facts.sets}', l.setsWord),
      if (_has(CardPart.records) && facts.records > 0)
        ('${facts.records}', l.recordsWord(facts.records)),
    ];
    // The first number fills the card, so it is not said twice.
    final total = look.art == CardArt.total ? numbers.firstOrNull : null;
    final withPhoto = look.art == CardArt.photo && photo != null;
    final story = look.shape == CardShape.story;
    final title = Text(
      l.workoutDone(facts.workout.day),
      maxLines: 2,
      style: askStyle(l, story ? 56 : 42),
    );
    final bottom = [
      if (numbers.skip(total == null ? 0 : 1) case final row
          when row.isNotEmpty) ...[
        _numbers(row),
        const SizedBox(height: 12),
      ],
      Row(
        children: [
          Wordmark(
            arabic: l.isArabic,
            height: l.isArabic ? 28 : 21,
            color: look.world.ink,
          ),
          const Spacer(),
          if (_has(CardPart.date))
            Text(
              l.longDate(facts.workout.date),
              style: const TextStyle(fontSize: 18, height: 1.2),
            ),
        ],
      ),
    ];
    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        width: 360,
        height: look.shape.height,
        child: InWorld(
          look.world,
          // A story keeps its ends free, where the buttons of the app are.
          child: withPhoto
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Image.memory(
                        photo!,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        excludeFromSemantics: true,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(22, 16, 22, story ? 72 : 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [title, const SizedBox(height: 8), ...bottom],
                      ),
                    ),
                  ],
                )
              : Padding(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    story ? 72 : 20,
                    22,
                    story ? 72 : 18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      title,
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: LayoutBuilder(
                            builder: (_, box) => _art(l, box, total),
                          ),
                        ),
                      ),
                      ...bottom,
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  /// They shrink together, so that none looks less than the others.
  Widget _numbers(Iterable<(String, String)> numbers) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 316),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 18,
        children: [
          for (final (value, unit) in numbers)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 36,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(unit, style: const TextStyle(fontSize: 18)),
              ],
            ),
        ],
      ),
    ),
  );

  Widget _art(AppLocalizations l, BoxConstraints box, (String, String)? total) {
    final top = facts.top;
    switch (look.art) {
      case CardArt.lift when top != null:
        return Column(
          children: [
            Expanded(
              child: FittedBox(child: ExercisePicture(top.exercise, size: 300)),
            ),
            const SizedBox(height: 6),
            _line(
              l,
              nameOf(l, top.exercise),
              _heavy || top.weight == 0 ? wordsOf(l, top) : null,
            ),
          ],
        );
      case CardArt.total:
        if (total == null) return const SizedBox();
        final camels = facts.volume ~/ 500;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: FittedBox(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  total.$1,
                  style: const TextStyle(
                    fontSize: 200,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Text(
              total.$2,
              style: const TextStyle(
                fontSize: 30,
                height: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (_heavy && camels > 0)
              Text(
                '${l.camels(camels)}.',
                style: const TextStyle(fontSize: 21, height: 1.3),
              ),
          ],
        );
      case CardArt.list:
        const row = 46.0;
        final room = max(1, box.maxHeight ~/ row);
        final shown = facts.lifts.length > room
            ? max(1, room - 1)
            : facts.lifts.length;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (best, count) in facts.lifts.take(shown))
              SizedBox(
                height: row,
                child: Row(
                  children: [
                    ExercisePicture(best.exercise, size: 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _line(
                        l,
                        nameOf(l, best.exercise),
                        _heavy || best.weight == 0
                            ? wordsOf(l, best)
                            : l.setCount(count),
                      ),
                    ),
                  ],
                ),
              ),
            if (shown < facts.lifts.length && room > 1)
              SizedBox(
                height: row,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l.moreOfThem(facts.lifts.length - shown),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
          ],
        );
      case CardArt.pet:
        return FittedBox(
          child: SizedBox(
            width: 316,
            height: 222,
            // Without the weight shown, his bar does not give it away.
            child: _Lifter(_heavy ? top?.weight ?? 0 : 60),
          ),
        );
      default:
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: BodyMap(
            levelsOf([for (final (s, _) in facts.lifts) s.exercise]),
            height: box.maxHeight,
            lit: look.world == World.done ? litOnLime : null,
          ),
        );
    }
  }

  /// A name, and what was done at the other end of the line.
  Widget _line(AppLocalizations l, String name, String? done) => Row(
    children: [
      Expanded(
        child: Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 18, height: 1.1),
        ),
      ),
      if (done != null) ...[
        const SizedBox(width: 10),
        Text(
          done,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
      ],
    ],
  );
}

/// Him, lifting what was lifted.
class _Lifter extends StatefulWidget {
  final double weight;

  const _Lifter(this.weight);

  @override
  State<_Lifter> createState() => _LifterState();
}

class _LifterState extends State<_Lifter> {
  final _pet = Pet(x: 158, y: 212, scale: 0.73)..be(Habitually.lift);

  void _load() => _pet.load(platesFor(widget.weight, bars.first));

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_Lifter old) {
    super.didUpdateWidget(old);
    _load();
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PetView(_pet);
}
