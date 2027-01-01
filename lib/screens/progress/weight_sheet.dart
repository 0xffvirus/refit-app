import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../providers/fitness_provider.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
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
  final kg = await askWheel(
    context,
    title: isSameDay(day, DateTime.now())
        ? l.weightToday
        : l.weightOn(l.shortMonthDay(day)),
    unit: l.kg,
    min: 20,
    max: 300,
    step: 0.1,
    value: value ?? fitness.latestWeight?.weight ?? 70,
    pet: pet,
  );
  if (kg == null) return;
  final undo = await fitness.logWeight(
    day,
    double.parse(kg.toStringAsFixed(2)),
  );
  if (!context.mounted) return;
  showMessage(
    context,
    l.saved('${formatNumber(kg, decimals: 1)} ${l.kg}'),
    onUndo: undo,
  );
}

/// Asks for the weight to reach, which may also be none.
Future<void> changeWeightGoal(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final fitness = context.read<FitnessProvider>();
  final was = fitness.weightGoal;
  var goal = was ?? fitness.latestWeight?.weight.roundToDouble() ?? 70;
  final saved = await showSheet<(double?,)>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wheel(
            min: 20,
            max: 300,
            step: 0.5,
            value: goal,
            unit: l.kg,
            label: l.whereTo,
            onChanged: (v) => goal = v,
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
    final kg => l.goalIs('${formatNumber(kg, decimals: 1)} ${l.kg}'),
  }, onUndo: undo);
}
