import 'dart:math';
import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/number_input.dart';
import '../../widgets/calculator.dart';
import '../../widgets/ui.dart';

const _repsAtPercent = {95: 2, 90: 4, 85: 6, 80: 8, 75: 10, 70: 12, 65: 15};

class OneRepMaxScreen extends StatefulWidget {
  const OneRepMaxScreen({super.key});

  @override
  State<OneRepMaxScreen> createState() => _OneRepMaxScreenState();
}

class _OneRepMaxScreenState extends State<OneRepMaxScreen> {
  final _weight = TextEditingController();
  final _reps = TextEditingController();

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final weight = positive(_weight);
    final reps = parseWholeNumber(_reps.text);
    // The formulas stop making sense beyond twelve.
    final ready = weight != null && reps != null && reps >= 1 && reps <= 12;
    final formulas = !ready
        ? const <String, double>{}
        : reps == 1
        ? {'': weight}
        : {
            'Epley': weight * (1 + reps / 30),
            'Brzycki': weight * (36 / (37 - reps)),
            'Lombardi': weight * pow(reps, 0.10).toDouble(),
          };
    String kg(double value) => '${value.toStringAsFixed(1)} ${l.kg}';

    return CalculatorPage(
      title: l.oneRmTitle,
      children: [
        NumberField(
          controller: _weight,
          label: l.liftedWeight,
          unit: l.kg,
          onChanged: () => setState(() {}),
        ),
        NumberField(
          controller: _reps,
          label: l.repsCount,
          whole: true,
          valid: (reps) => reps <= 12,
          onChanged: () => setState(() {}),
        ),
        if (formulas.isNotEmpty) ...[
          ResultPanel(
            label: l.estimatedMax,
            value: _mean(formulas).toStringAsFixed(1),
            unit: l.kg,
          ),
          SectionLabel(l.percentageTable),
          Panel.rows(
            children: [
              for (final MapEntry(key: percent, value: reps)
                  in _repsAtPercent.entries)
                ItemRow(
                  title: '$percent%',
                  subtitle: '$reps ${l.rep}',
                  value: kg(_mean(formulas) * percent / 100),
                ),
            ],
          ),
          if (formulas.length > 1) ...[
            SectionLabel(l.formulaBreakdown),
            Panel.rows(
              children: [
                for (final MapEntry(key: name, :value) in formulas.entries)
                  ItemRow(title: name, value: kg(value)),
              ],
            ),
          ],
        ],
        CalculatorNotes(notes: [l.oneRmDisclaimer]),
      ],
    );
  }

  double _mean(Map<String, double> values) =>
      values.values.reduce((a, b) => a + b) / values.length;
}
