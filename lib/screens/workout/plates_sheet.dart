import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'workout_bits.dart';

/// What to put on each side for [weight]. Gives back the weight of the bar.
Future<double?> showPlates(BuildContext context, double weight, double bar) =>
    showSheet<double>(
      context,
      _Plates(weight, bar),
      title: AppLocalizations.of(context).whatToLoad,
      world: World.move,
    );

class _Plates extends StatefulWidget {
  final double weight, bar;

  const _Plates(this.weight, this.bar);

  @override
  State<_Plates> createState() => _PlatesState();
}

class _PlatesState extends State<_Plates> {
  late double _bar = widget.bar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final plates = platesFor(widget.weight, _bar);
    final side = plates.fold(0.0, (sum, p) => sum + p);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 150,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                textDirection: TextDirection.ltr,
                children: [
                  _steel(70, 14),
                  _steel(12, 30),
                  for (final plate in plates) _disc(plate),
                  _steel(64, 20),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Panel.rows(
          children: [
            ItemRow(
              title: l.eachSide,
              value: plates.isEmpty
                  ? l.justTheBar
                  : '\u2066${plates.map(kilos).join(' + ')}\u2069',
            ),
            ItemRow(
              title: l.onTheBar,
              value: '${kilos(_bar + side * 2)} ${l.kg}',
            ),
          ],
        ),
        SectionLabel(l.theBar),
        Row(
          children: [
            for (final bar in const [20.0, 15.0, 10.0])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Choice(
                    label: '${kilos(bar)} ${l.kg}',
                    selected: _bar == bar,
                    onTap: () => setState(() => _bar = bar),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        BigButton(l.good, onPressed: () => Navigator.pop(context, _bar)),
      ],
    );
  }

  Widget _steel(double width, double height) =>
      Container(width: width, height: height, color: World.move.deeper);

  Widget _disc(double plate) {
    final light = plate < 5;
    return Container(
      width: light ? 26 : 34,
      height: switch (plate) {
        >= 20 => 146,
        15 => 124,
        10 => 104,
        5 => 84,
        _ => 64,
      },
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(
        color: switch (plate) {
          25 => World.move.ink,
          20 => World.water.deeper,
          15 => World.calm.field,
          10 => World.done.field,
          _ => World.move.light,
        },
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: RotatedBox(
        quarterTurns: 3,
        child: Text(
          kilos(plate),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: light ? 16 : 20,
            fontWeight: FontWeight.w800,
            color: plate >= 20 ? World.move.light : World.move.ink,
          ),
        ),
      ),
    );
  }
}
