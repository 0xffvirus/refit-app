import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../services/people.dart';
import '../../services/sounds.dart';
import '../../utils/world.dart';
import '../../widgets/marked_text.dart';
import '../../widgets/ui.dart';
import '../workout/workout_bits.dart';

/// One answer as wide as the screen, filled when it is the one.
class Answer extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const Answer(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return Pressable(
      selected: selected,
      radius: 28,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? world.ink : world.light,
          borderRadius: BorderRadius.circular(28),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 26,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: selected ? world.field : world.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// One part of the day to begin with, in its colour.
typedef Part = ({
  World world,
  String art,
  String name,
  String big,
  VoidCallback? onTap,
});

class PlanBands extends StatelessWidget {
  final List<Part> parts;

  const PlanBands(this.parts, {super.key});

  @override
  Widget build(BuildContext context) => _Bands([
    for (final part in parts)
      (
        world: part.world,
        art: part.art,
        onTap: part.onTap,
        words: [
          Text(part.name, style: const TextStyle(fontSize: 18, height: 1.2)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              part.big,
              style: const TextStyle(
                fontSize: 32,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
  ]);
}

/// Wide shapes that belong together, each in its world. One with [onTap] can
/// be changed.
class _Bands extends StatelessWidget {
  final List<
    ({World world, String art, List<Widget> words, VoidCallback? onTap})
  >
  bands;

  const _Bands(this.bands);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 3,
    children: [
      for (final (i, band) in bands.indexed)
        InWorld(
          band.world,
          paint: false,
          child: _tappable(
            band.onTap,
            Container(
              constraints: const BoxConstraints(minHeight: 84),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: band.world.field,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(i == 0 ? 26 : 8),
                  bottom: Radius.circular(i == bands.length - 1 ? 26 : 8),
                ),
              ),
              child: Row(
                children: [
                  ObjectArt(band.art, size: 62),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: band.words,
                    ),
                  ),
                  if (band.onTap != null) ...[
                    const SizedBox(width: 8),
                    AppIcon('edit', size: 24, color: band.world.ink),
                  ],
                ],
              ),
            ),
          ),
        ),
    ],
  );

  /// What can't be changed is no button for a screen reader either.
  Widget _tappable(VoidCallback? onTap, Widget child) => onTap == null
      ? MergeSemantics(child: child)
      : Pressable(onTap: onTap, scale: 0.98, radius: 26, child: child);
}

/// Shows what telling him does, with a sentence that is not theirs: it types
/// itself, and what counts lands below. Nothing of it is logged or sent.
class TellSample extends StatefulWidget {
  final Pet pet;

  /// The scene he stands in, between the words and what lands.
  final Widget stage;

  const TellSample(this.pet, {super.key, required this.stage});

  @override
  State<TellSample> createState() => _TellSampleState();
}

class _TellSampleState extends State<TellSample>
    with SingleTickerProviderStateMixin {
  /// When the sentence is there, and when each part lands, of the whole.
  static const _typed = 0.34, _lands = [0.42, 0.66, 0.88];

  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5600),
  )..addListener(_follow);
  int _landed = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_time.isAnimating || _time.value > 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _landed = _lands.length;
      _time.value = 1;
    } else {
      _time.forward();
    }
  }

  void _follow() {
    final landed = _lands.where((at) => at <= _time.value).length;
    if (landed > _landed) {
      HapticFeedback.lightImpact();
      Sounds.play(Sound.pop);
      switch (landed) {
        case 1:
          widget.pet.act(PetAct.drink, item: 'big');
        case 2:
          widget.pet.act(PetAct.eat, item: 'shawarma');
        default:
          widget.pet.act(PetAct.cheer);
      }
      _landed = landed;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (:text, :water, :food, :habit) = l.sampleDay;
    final parts = [
      (world: World.water, art: 'big', quote: water, big: '500 ${l.ml}'),
      (world: World.food, art: 'shawarma', quote: food, big: '520 ${l.kcal}'),
      (world: World.done, art: 'bookOpen', quote: habit, big: l.minutes(15)),
    ];
    Widget words(String text, int marked) => MarkedText(
      text,
      marks: [
        for (final part in parts.take(marked))
          (
            from: text.indexOf(part.quote),
            to: text.indexOf(part.quote) + part.quote.length,
            fill: part.world.field,
            ink: part.world.ink,
            struck: false,
          ),
      ],
      style: askStyle(l, 36).copyWith(height: l.isArabic ? 1.35 : 1.15),
    );
    final typed = (_time.value / _typed * text.length).round();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Semantics(
              label: text,
              excludeSemantics: true,
              child: SizedBox(
                height: 172,
                child: LayoutBuilder(
                  builder: (context, box) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.topStart,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Stack(
                        children: [
                          // Keeps the room that the whole of it needs.
                          Visibility.maintain(
                            visible: false,
                            child: words(text, parts.length),
                          ),
                          Positioned.fill(
                            child: words(
                              text.substring(0, typed.clamp(0, text.length)),
                              _landed,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: widget.stage),
          ColoredBox(
            color: World.night.deep,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                spacing: 3,
                children: [
                  for (final (i, part) in parts.indexed)
                    Expanded(child: _tile(part.world, part.art, part.big, i)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(World world, String art, String big, int i) {
    final here = i < _landed;
    return AnimatedScale(
      scale: here ? 1 : 0.7,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: here ? 1 : 0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: 116,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: world.field,
            borderRadius: BorderRadiusDirectional.horizontal(
              start: Radius.circular(i == 0 ? 26 : 8),
              end: Radius.circular(i == 2 ? 26 : 8),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ObjectArt(art, size: 56),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  big,
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: world.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What else there is, each in a line. Only what this build has.
class MoreToFind extends StatelessWidget {
  /// Left out for who has just moved it.
  final bool lifts;

  const MoreToFind({super.key, required this.lifts});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _Bands([
      for (final (world, art, what) in [
        if (lifts) (World.move, 'dumbbell', 'lifts'),
        (World.food, 'qr', 'scan'),
        (World.done, 'plant', 'place'),
        if (People.instance.available) (World.visitor, 'whistle', 'coach'),
        (World.wine, 'lantern', 'fasting'),
        (World.water, 'phone', 'widgets'),
      ])
        (
          world: world,
          art: art,
          onTap: null,
          words: [
            Text(
              l.alsoHas(what).$1,
              style: const TextStyle(
                fontSize: 23,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              l.alsoHas(what).$2,
              style: const TextStyle(fontSize: 17, height: 1.25),
            ),
          ],
        ),
    ]);
  }
}
