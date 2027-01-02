import 'package:flutter/material.dart';
import '../../art/drawing.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';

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

/// Wide shapes that belong together, each in its world. One with an `onTap` can
/// be changed.
class PlanBands extends StatelessWidget {
  final List<Part> parts;

  const PlanBands(this.parts, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 3,
    children: [
      for (final (i, band) in parts.indexed)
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
                  bottom: Radius.circular(i == parts.length - 1 ? 26 : 8),
                ),
              ),
              child: Row(
                children: [
                  ObjectArt(band.art, size: 62),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          band.name,
                          style: const TextStyle(fontSize: 18, height: 1.2),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            band.big,
                            style: const TextStyle(
                              fontSize: 32,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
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
