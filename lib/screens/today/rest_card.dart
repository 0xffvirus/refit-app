import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/fasting_service.dart';
import '../../services/pet_service.dart';
import '../../utils/dates.dart';
import '../../utils/world.dart';
import '../../widgets/dock.dart';
import '../../widgets/ui.dart';
import '../fasting/fasting_screen.dart';
import 'ask.dart';
import 'ask_card.dart';

/// Nothing to ask now: he gets on with something of his own, and the list says
/// what comes next.
class RestCard extends StatefulWidget {
  /// Everything for today is done.
  final bool done;
  final List<Coming> later;
  final double top;
  final AskFace Function(Ask) label;
  final ValueChanged<Ask> onPick;

  /// He was tapped.
  final VoidCallback onPet;
  final DateTime now;

  const RestCard({
    super.key,
    required this.done,
    required this.later,
    required this.top,
    required this.label,
    required this.onPick,
    required this.onPet,
    required this.now,
  });

  @override
  State<RestCard> createState() => _RestCardState();
}

class _RestCardState extends State<RestCard> {
  late Pet _pet;
  Timer? _yawn;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  @override
  void didUpdateWidget(RestCard old) {
    super.didUpdateWidget(old);
    if (old.done != widget.done) {
      _pet.dispose();
      _begin();
    } else if (widget.done && !isLate(old.now) && isLate(widget.now)) {
      _nodOff(1400);
    }
  }

  void _begin() {
    _yawn?.cancel();
    _pet = Pet(
      x: widget.done ? 200 : 190,
      y: 204,
      scale: widget.done ? 0.78 : 0.9,
      instead: widget.done ? 'sun' : 'moon',
    );
    if (widget.done) {
      _pet.act(PetAct.cheer).then((_) {
        if (!mounted) return;
        _pet.be(Habitually.sit);
        if (isLate(widget.now)) _nodOff(3000);
      });
    } else {
      _pet.be(Habitually.sit);
      _nodOff(1400);
    }
  }

  /// Late at night he fights it once before he sleeps.
  void _nodOff(int wait) {
    _yawn?.cancel();
    _yawn = Timer(Duration(milliseconds: wait), () async {
      await _pet.act(isLate(widget.now) ? PetAct.doze : PetAct.yawn);
      if (mounted) _pet.be(Habitually.sleep);
    });
  }

  @override
  void dispose() {
    _yawn?.cancel();
    _pet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = l.isArabic;
    final world = widget.done ? World.done : World.night;
    final phase = FastingService.instance.phaseAt(widget.now);
    final rows = <({World world, String time, String text, VoidCallback onTap})>[
      if (phase != null)
        (
          world: World.wine,
          time: clockTime(phase.to),
          text:
              '${l.duration(Duration(minutes: (phase.to.difference(widget.now).inSeconds / 60).ceil()))} '
              '${phase.fasting ? l.untilIftar : l.untilSuhoorEnds}',
          onTap: () => open(context, const FastingScreen()),
        ),
      for (final c in widget.later)
        (
          world: widget.label(c.ask).world,
          time: clockTime(c.at),
          text: widget.label(c.ask).question,
          onTap: () => widget.onPick(c.ask),
        ),
    ].take(3).toList();

    return InWorld(
      world,
      child: LayoutBuilder(
        builder: (context, box) {
          final list = rows.length * 61.0;
          final bottom = Dock.spaceOf(context) + 12;
          // The ground runs from above the list to the bottom edge.
          final ground = box.maxHeight - bottom - list - 22;
          final wordsEnd = ground - 150;
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _GroundPainter(
                    world,
                    ground,
                    sun: widget.done,
                    mirror: arabic,
                  ),
                ),
              ),
              if (widget.done)
                for (final (art, x, y) in const [
                  ('dumbbell', .13, 4.0),
                  ('book', .29, -20.0),
                  ('shoes', .77, -16.0),
                  ('plant', .9, 10.0),
                ])
                  Positioned(
                    left: box.maxWidth * (arabic ? 1 - x : x) - 42,
                    top: ground + y - 78,
                    child: ObjectArt(art, size: 84),
                  ),
              Positioned(
                left: (box.maxWidth - 390) / 2,
                width: 390,
                top: ground - 200,
                height: 300,
                child: IgnorePointer(child: PetView(_pet)),
              ),
              Positioned(
                left: (box.maxWidth - 200) / 2,
                width: 200,
                top: ground - 150,
                height: 160,
                child: Semantics(
                  button: true,
                  label: l.placeOf(
                    context.watch<PetService>().mode == PetMode.off
                        ? null
                        : petName(context),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _pet.act(PetAct.poke);
                      widget.onPet();
                    },
                  ),
                ),
              ),
              PositionedDirectional(
                start: 22,
                end: 22,
                top: widget.top,
                height: max(90, wordsEnd - widget.top),
                child: FittedWords(
                  title: widget.done ? l.allDone : l.thatsAll,
                  note: widget.later.isEmpty
                      ? l.seeYouTomorrow
                      : l.nextAt(clockTime(widget.later.first.at)),
                  size: arabic ? 58 : 76,
                  arabic: arabic,
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: bottom,
                child: Column(
                  children: [
                    for (final (i, r) in rows.indexed) ...[
                      if (i > 0) const SizedBox(height: 3),
                      _row(r, first: i == 0, last: i == rows.length - 1),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(
    ({World world, String time, String text, VoidCallback onTap}) row, {
    required bool first,
    required bool last,
  }) => Pressable(
    onTap: row.onTap,
    scale: 0.98,
    child: Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: row.world.field,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(first ? 26 : 8),
          bottom: Radius.circular(last ? 26 : 8),
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: 21, height: 1.25, color: row.world.ink),
        child: Row(
          children: [
            SizedBox(
              width: 62,
              child: Text(
                row.time,
                maxLines: 1,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: Text(
                row.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _GroundPainter extends CustomPainter {
  final World world;
  final double ground;
  final bool sun;
  final bool mirror;

  _GroundPainter(
    this.world,
    this.ground, {
    required this.sun,
    required this.mirror,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final w = size.width;
    if (sun) {
      canvas.drawCircle(
        Offset(w / 2, ground - 66),
        100,
        Paint()..color = world.light,
      );
    } else {
      // A moon: a disc with a bite out of it.
      canvas
        ..drawCircle(
          Offset(w * .76, ground - 92),
          62,
          Paint()..color = World.calm.field,
        )
        ..drawCircle(
          Offset(w * .82, ground - 106),
          54,
          Paint()..color = world.field,
        );
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, ground - 30)
        ..cubicTo(w * .28, ground - 56, w * .67, ground - 6, w, ground - 34)
        ..lineTo(w, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = world.deep,
    );
  }

  @override
  bool shouldRepaint(_GroundPainter old) =>
      old.world != world || old.ground != ground || old.mirror != mirror;
}
