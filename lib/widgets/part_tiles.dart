import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../art/drawing.dart';
import '../l10n/app_localizations.dart';
import '../services/parts.dart';
import '../utils/world.dart';
import 'ui.dart';

/// The colour and the object of a part.
(World, String) lookOf(AppPart part) => switch (part) {
  AppPart.habits => (World.done, 'book'),
  AppPart.water => (World.water, 'big'),
  AppPart.food => (World.food, 'kabsa'),
  AppPart.workout => (World.move, 'dumbbell'),
  AppPart.sleep => (World.calm, 'bed'),
  AppPart.body => (World.calm, 'scales'),
  AppPart.fasting => (World.wine, 'lantern'),
  AppPart.coach => (World.visitor, 'whistle'),
};

/// The parts of the app, lit when they are shown.
class PartTiles extends StatelessWidget {
  final bool Function(AppPart) shown;
  final ValueChanged<AppPart> onTap;

  const PartTiles({super.key, required this.shown, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final all = Parts.all;
    return Column(
      spacing: 6,
      children: [
        for (var i = 0; i < all.length; i += 2)
          Row(
            spacing: 6,
            children: [
              Expanded(child: _tile(context, all[i])),
              Expanded(
                child: i + 1 < all.length
                    ? _tile(context, all[i + 1])
                    : const SizedBox(),
              ),
            ],
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, AppPart part) {
    final name = AppLocalizations.of(context).partName(part);
    final on = shown(part);
    final (world, art) = lookOf(part);
    final here = on ? world : World.night;
    final time = Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 200,
    );
    return InWorld(
      here,
      paint: false,
      child: Pressable(
        label: name,
        selected: on,
        radius: 26,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap(part);
        },
        child: AnimatedContainer(
          duration: time,
          height: 116,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: on ? world.field : World.night.deep,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                end: 8,
                bottom: -2,
                child: AnimatedOpacity(
                  duration: time,
                  opacity: on ? 1 : 0.28,
                  child: ObjectArt(art, size: 88),
                ),
              ),
              PositionedDirectional(
                start: 16,
                end: 46,
                top: 10,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.topStart,
                  child: Text(
                    // Two words are two lines, and none is broken.
                    name.replaceFirst(' ', '\n'),
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.2),
                    style: TextStyle(
                      fontSize: 23,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: on ? world.ink : World.night.quiet,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                end: 10,
                top: 10,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: on ? world.ink : World.night.deeper,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: AppIcon(
                      on ? 'check' : 'plus',
                      size: 18,
                      color: on ? world.field : World.night.ink,
                    ),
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
