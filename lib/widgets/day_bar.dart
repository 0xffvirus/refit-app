import 'package:flutter/material.dart';
import '../utils/world.dart';

/// A bar that fills behind its own words.
class FillBar extends StatelessWidget {
  final double value;
  final String text;
  final World world;
  final double height;
  final BorderRadiusGeometry radius;

  const FillBar({
    super.key,
    required this.value,
    required this.text,
    required this.world,
    this.height = 44,
    this.radius = const BorderRadius.all(Radius.circular(16)),
  });

  @override
  Widget build(BuildContext context) {
    final here = World.of(context);
    final track = here == World.night ? here.deeper : here.ink;
    final words = here == World.night || here == World.wine
        ? World.night.ink
        : here.field;
    Widget label(Color color) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            style: TextStyle(
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ),
    );

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.isFinite ? value.clamp(0, 1) : 0),
          duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 500,
          ),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: here == World.wine ? here.deep : track,
                child: label(words),
              ),
              ExcludeSemantics(
                child: ClipRect(
                  clipper: _Part(v, Directionality.of(context)),
                  child: ColoredBox(
                    color: world == here ? here.light : world.field,
                    child: label(world.ink),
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

class _Part extends CustomClipper<Rect> {
  final double part;
  final TextDirection direction;

  _Part(this.part, this.direction);

  @override
  Rect getClip(Size size) => direction == TextDirection.rtl
      ? Rect.fromLTRB(size.width * (1 - part), 0, size.width, size.height)
      : Rect.fromLTWH(0, 0, size.width * part, size.height);

  @override
  bool shouldReclip(_Part old) =>
      old.part != part || old.direction != direction;
}
