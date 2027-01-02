import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/pet_service.dart';
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';

/// What to put on each side for [weight], with him under it. Gives back the
/// weight, which can be changed here, and that of the bar.
Future<(double, double)?> showPlates(
  BuildContext context,
  double weight,
  double bar,
) => showSheet<(double, double)>(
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
  late double _weight = widget.weight;
  late double _bar = widget.bar;
  final _pet = Pet(x: 0, y: 212, scale: 0.73)..be(Habitually.lift);

  @override
  void initState() {
    super.initState();
    _pet.load(platesFor(_weight, _bar));
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  void _set({double? weight, double? bar}) {
    setState(() {
      _weight = weight ?? _weight;
      _bar = bar ?? _bar;
    });
    _pet.load(platesFor(_weight, _bar));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final plates = platesFor(_weight, _bar);
    final side = plates.fold(0.0, (sum, p) => sum + p);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.watch<PetService>().mode == PetMode.full)
          SizedBox(
            height: 222,
            child: LayoutBuilder(
              builder: (context, box) => PetView(_pet..x = box.maxWidth / 2),
            ),
          )
        else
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
        const SizedBox(height: 12),
        Container(
          height: 88,
          decoration: BoxDecoration(
            color: World.move.ink,
            borderRadius: BorderRadius.circular(26),
          ),
          clipBehavior: Clip.antiAlias,
          child: Ruler(
            min: Load.bar.min,
            max: Load.bar.max,
            step: Load.bar.step,
            every: Load.bar.every,
            value: massShown(_weight),
            label: l.weight,
            say: (v) => '${formatNumber(v, decimals: 1)} ${l.kg}',
            inverted: true,
            onChanged: (v) => _set(weight: massStored(v)),
          ),
        ),
        const SizedBox(height: 12),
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
            for (final bar in bars)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Choice(
                    label: '${kilos(bar)} ${l.kg}',
                    selected: _bar == bar,
                    onTap: () => _set(bar: bar),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        BigButton(
          l.good,
          onPressed: () => Navigator.pop(context, (_weight, _bar)),
        ),
      ],
    );
  }

  Widget _steel(double width, double height) =>
      Container(width: width, height: height, color: World.move.deeper);

  Widget _disc(double plate) {
    final light = plate < 4;
    return Container(
      width: light ? 26 : 34,
      height: switch (plate) {
        >= 20 => 146,
        >= 15 => 124,
        >= 10 => 104,
        >= 4 => 84,
        _ => 64,
      },
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(
        color: switch (plate) {
          >= 25 => World.move.ink,
          >= 20 => World.water.deeper,
          >= 15 => World.calm.field,
          >= 10 => World.done.field,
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
