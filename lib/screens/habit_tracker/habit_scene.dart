import 'dart:math';
import 'package:flutter/material.dart';
import '../../art/drawing.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../utils/habit_icons.dart';
import '../../utils/world.dart';

/// He does [habit], or thinks about one when there is none yet.
void actOut(Pet pet, Habit? habit) {
  if (habit == null) return pet.be(Habitually.think);
  final art = habitArt(habit.icon, habit.name);
  pet.instead = art;
  switch (habit.icon) {
    case 'call':
      pet.be(Habitually.listen, item: art);
    case 'stretch':
      pet
        ..be(Habitually.idle, item: art)
        ..act(PetAct.stretch);
    default:
      switch (art) {
        case 'bookOpen':
          pet.be(Habitually.read, item: art);
        case 'shoes':
          pet.be(Habitually.run, item: art);
        case 'bed' || 'moon':
          pet.be(Habitually.sleep, item: art);
        case 'pad' || 'pen':
          pet.be(Habitually.write, item: art);
        case 'dumbbell':
          pet
            ..be(Habitually.hold, item: art)
            ..act(PetAct.gym);
        default:
          pet.be(Habitually.hold, item: art);
      }
  }
}

/// A hill with him on it, doing the habit. Quran and prayer have an arch with
/// a lamp there instead, and he is not in it.
class HabitScene extends StatefulWidget {
  final Habit? habit;

  /// Where he stands, out of 390.
  final double x;
  final bool flip;

  /// The pale sun behind him.
  final bool sun;

  /// Whether the lamp in the arch is on.
  final bool lit;

  /// He is glad about it, each time this turns true.
  final bool cheer;

  const HabitScene(
    this.habit, {
    super.key,
    this.x = 195,
    this.flip = false,
    this.sun = false,
    this.lit = true,
    this.cheer = false,
  });

  @override
  State<HabitScene> createState() => _HabitSceneState();
}

class _HabitSceneState extends State<HabitScene> {
  late final _pet = Pet(x: widget.x, y: 268, flip: widget.flip);

  bool get _sacred => switch (widget.habit) {
    null => false,
    final habit => isPrayer(habit.icon, habit.name),
  };

  @override
  void initState() {
    super.initState();
    widget.cheer ? _cheer() : actOut(_pet, widget.habit);
  }

  @override
  void didUpdateWidget(HabitScene old) {
    super.didUpdateWidget(old);
    if (widget.cheer && !old.cheer) {
      _cheer();
    } else if (widget.cheer != old.cheer ||
        old.habit?.icon != widget.habit?.icon ||
        old.habit?.name != widget.habit?.name) {
      actOut(_pet, widget.habit);
    } else if (old.habit?.target != widget.habit?.target) {
      _pet.kick(Joint.sq, -1.5);
    }
  }

  /// He puts down what he had first.
  void _cheer() {
    final habit = widget.habit;
    if (habit == null || _sacred) return;
    _pet
      ..instead = habitArt(habit.icon, habit.name)
      ..be(Habitually.sit)
      ..act(PetAct.cheer);
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        // A little air above his ears.
        final k = min(box.maxWidth / 390, box.maxHeight / 345);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (widget.sun && !_sacred)
              PositionedDirectional(
                end: 4,
                bottom: 96 * k,
                child: Container(
                  width: 176 * k,
                  height: 176 * k,
                  decoration: BoxDecoration(
                    color: world.light,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            Positioned.fill(
              child: CustomPaint(
                painter: HabitGround(
                  world,
                  56 * k,
                  mirror: Directionality.of(context) == TextDirection.rtl,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 300 * k,
              child: FittedBox(
                child: SizedBox(
                  width: 390,
                  height: 300,
                  child: _sacred
                      ? CustomPaint(
                          painter: _PlacePainter(
                            world,
                            habitArt(widget.habit!.icon, widget.habit!.name),
                            x: Directionality.of(context) == TextDirection.rtl
                                ? 390 - widget.x
                                : widget.x,
                            lit: widget.lit,
                          ),
                        )
                      : GestureDetector(
                          excludeFromSemantics: true,
                          onTap: () => _pet.act(PetAct.poke),
                          child: PetView(_pet),
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The hill, [height] above the lower edge. What is below it continues in the
/// same colour.
class HabitGround extends CustomPainter {
  final World world;
  final double height;
  final bool mirror;

  const HabitGround(this.world, this.height, {required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final w = size.width, y = size.height - height;
    canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..cubicTo(w * 0.28, y - 24, w * 0.64, y + 26, w, y - 4)
        // A little further, so no line shows where the two meet.
        ..lineTo(w, size.height + 1)
        ..lineTo(0, size.height + 1)
        ..close(),
      Paint()..color = world.deep,
    );
  }

  @override
  bool shouldRepaint(HabitGround old) =>
      old.world != world || old.height != height || old.mirror != mirror;
}

/// An arch, a lamp, and a stand or a mat.
class _PlacePainter extends CustomPainter {
  final World world;
  final String art;
  final double x;
  final bool lit;

  const _PlacePainter(
    this.world,
    this.art, {
    required this.x,
    required this.lit,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const floor = 268.0;
    Path arch(double r) => Path()
      ..moveTo(x - r, floor)
      ..lineTo(x - r, floor - 150)
      ..arcToPoint(Offset(x + r, floor - 150), radius: Radius.circular(r))
      ..lineTo(x + r, floor)
      ..close();
    canvas
      ..drawPath(arch(92), Paint()..color = world.deep)
      ..drawPath(arch(80), Paint()..color = world.light)
      ..drawLine(
        Offset(x, floor - 230),
        Offset(x, floor - 196),
        Paint()
          ..color = world.deeper
          ..strokeWidth = 4,
      );
    void draw(String name, double size, double bottom, {bool lit = true}) {
      canvas
        ..save()
        ..translate(x - size / 2, bottom - size * 112 / 120)
        ..scale(size / 120);
      Drawing.object(name).paint(canvas, world, lit: lit);
      canvas.restore();
    }

    draw('lantern', 70, floor - 128, lit: lit);
    draw(art == 'lantern' ? 'stand' : art, 128, floor + 8);
  }

  @override
  bool shouldRepaint(_PlacePainter old) =>
      old.world != world || old.art != art || old.x != x || old.lit != lit;
}
