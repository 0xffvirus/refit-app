import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../providers/fitness_provider.dart';
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';

/// Logs the weight of [date], or of today. Starts at [value] or at the last
/// weight there is.
Future<void> logWeight(
  BuildContext context, {
  DateTime? date,
  double? value,
}) async {
  final l = AppLocalizations.of(context);
  final fitness = context.read<FitnessProvider>();
  final day = date ?? addDays(DateTime.now(), 0);
  final pet = Pet(x: 0, y: 132, scale: 0.46, instead: 'scales')
    ..be(Habitually.turn);
  final shown = await askWheel(
    context,
    title: isSameDay(day, DateTime.now())
        ? l.weightToday
        : l.weightOn(l.shortMonthDay(day)),
    unit: l.kg,
    min: usUnits ? 44 : 20,
    max: usUnits ? 660 : 300,
    step: usUnits ? 0.2 : 0.1,
    value: massShown(value ?? fitness.latestWeight?.weight ?? 70),
    pet: pet,
  );
  if (shown == null) return;
  final kg = massStored(shown);
  Sounds.play(Sound.done);
  final undo = await fitness.logWeight(
    day,
    double.parse(kg.toStringAsFixed(2)),
  );
  if (!context.mounted) return;
  showMessage(context, l.saved('${weightOf(kg)} ${l.kg}'), onUndo: undo);
}

/// Asks for the weight to reach, which may also be none.
Future<void> changeWeightGoal(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final fitness = context.read<FitnessProvider>();
  final was = fitness.weightGoal;
  var goal =
      was ??
      massStored(massShown(fitness.latestWeight?.weight ?? 70).roundToDouble());
  final saved = await showSheet<(double?,)>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wheel(
            min: usUnits ? 44 : 20,
            max: usUnits ? 660 : 300,
            step: usUnits ? 1 : 0.5,
            value: massShown(goal),
            unit: l.kg,
            label: l.whereTo,
            onChanged: (v) => goal = massStored(v),
          ),
          const SizedBox(height: 16),
          BigButton(l.save, onPressed: () => Navigator.pop(sheet, (goal,))),
          if (was != null) ...[
            const SizedBox(height: 6),
            BigButton(
              l.noGoal,
              quiet: true,
              onPressed: () => Navigator.pop(sheet, (null,)),
            ),
          ],
        ],
      ),
    ),
    title: l.whereTo,
    world: World.calm,
  );
  if (saved == null) return;
  final undo = await fitness.setWeightGoal(saved.$1);
  if (!context.mounted) return;
  showMessage(context, switch (saved.$1) {
    null => l.goalRemoved,
    final kg => l.goalIs('${weightOf(kg)} ${l.kg}'),
  }, onUndo: undo);
}
