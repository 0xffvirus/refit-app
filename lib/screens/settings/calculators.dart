import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/database_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/number_input.dart';
import '../../widgets/calculator.dart';
import '../../widgets/ui.dart';
import 'body_fat_screen.dart';

import 'ideal_weight_screen.dart';
import 'one_rep_max_screen.dart';

class CalculatorsScreen extends StatelessWidget {
  const CalculatorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.calculators)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Panel.rows(
            children: [
              for (final (icon, title, subtitle, screen) in [
                (
                  Icons.water_drop_outlined,
                  l.waterIntakeCalc,
                  l.waterIntakeDesc,
                  const WaterIntakeCalculatorScreen(),
                ),
                (
                  Icons.restaurant_outlined,
                  l.macroCalc,
                  l.macroCalcDesc,
                  const MacroCalculatorScreen(),
                ),
                (
                  Icons.monitor_weight_outlined,
                  l.bmiCalc,
                  l.bmiCalcDesc,
                  const BmiCalculatorScreen(),
                ),
                (
                  Icons.fitness_center_outlined,
                  l.oneRmCalc,
                  l.oneRmCalcDesc,
                  const OneRepMaxScreen(),
                ),
                (
                  Icons.percent_outlined,
                  l.bodyFatCalc,
                  l.bodyFatCalcDesc,
                  const BodyFatScreen(),
                ),
                (
                  Icons.accessibility_new_outlined,
                  l.idealWeightCalc,
                  l.idealWeightCalcDesc,
                  const IdealWeightScreen(),
                ),
              ])
                ItemRow(
                  icon: icon,
                  title: title,
                  subtitle: subtitle,
                  onTap: () => open(context, screen),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class WaterIntakeCalculatorScreen extends StatefulWidget {
  const WaterIntakeCalculatorScreen({super.key});

  @override
  State<WaterIntakeCalculatorScreen> createState() =>
      _WaterIntakeCalculatorScreenState();
}

class _WaterIntakeCalculatorScreenState
    extends State<WaterIntakeCalculatorScreen> {
  final _weight = TextEditingController();
  int _rate = 35;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final profile = await DatabaseService().fetchUserProfile();
    if (!mounted || _weight.text.isNotEmpty) return;
    setState(() => _weight.text = _typed(profile.weightKg));
  }

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final weight = positive(_weight);
    final ml = weight == null ? null : (weight * _rate).round();
    return CalculatorPage(
      title: l.waterIntakeCalc,
      children: [
        NumberField(
          controller: _weight,
          label: l.weightField,
          unit: l.kg,
          onChanged: () => setState(() {}),
        ),
        SectionLabel(l.consumptionRate),
        ChoiceRow(
          options: {30: l.lowRate, 33: l.mediumRate, 35: l.highRate},
          value: _rate,
          onChanged: (rate) => setState(() => _rate = rate),
        ),
        if (ml != null)
          ResultPanel(
            label: l.dailyNeeds,
            value: formatNumber(ml),
            unit: l.ml,
            children: [
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  context.read<WaterProvider>().setGoal(ml);
                  showMessage(context, l.waterGoalUpdated);
                },
                child: Text(l.setAsDailyGoal),
              ),
            ],
          ),
        CalculatorNotes(notes: [l.highRateNote, l.waterFormula]),
      ],
    );
  }
}

enum _Goal {
  aggressive(-625),
  cut(-400),
  maintain(0),
  lean(300);

  const _Goal(this.calories);
  final int calories;
}

const _activityFactors = [1.2, 1.375, 1.55, 1.725, 1.9];

/// Grams per kilo, the middle of the range each label names.
const _proteinPerKg = [0.9, 1.6, 1.9, 2.2];
const _fatPerKg = [0.7, 0.85, 1.0, 1.2];

class MacroCalculatorScreen extends StatefulWidget {
  const MacroCalculatorScreen({super.key});

  @override
  State<MacroCalculatorScreen> createState() => _MacroCalculatorScreenState();
}

class _MacroCalculatorScreenState extends State<MacroCalculatorScreen> {
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _age = TextEditingController();
  final _leanMass = TextEditingController();

  Gender _gender = Gender.male;
  bool _katch = false;
  int _activity = 2;
  _Goal _goal = _Goal.maintain;
  int _protein = 1;
  int _fat = 2;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final profile = await DatabaseService().fetchUserProfile();
    if (!mounted) return;
    setState(() {
      if (_weight.text.isEmpty) _weight.text = _typed(profile.weightKg);
      if (_height.text.isEmpty) _height.text = _typed(profile.heightCm);
      if (_age.text.isEmpty) _age.text = profile.age?.toString() ?? '';
      _gender = profile.gender ?? _gender;
    });
  }

  @override
  void dispose() {
    for (final c in [_weight, _height, _age, _leanMass]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Energy at rest: Katch-McArdle from lean mass, or Mifflin-St Jeor.
  double? get _bmr {
    final weight = positive(_weight);
    if (weight == null) return null;
    if (_katch) {
      final lean = positive(_leanMass);
      return lean == null || lean > weight ? null : 370 + 21.6 * lean;
    }
    final height = positive(_height);
    final age = parseWholeNumber(_age.text);
    if (height == null || age == null || age <= 0) return null;
    return 10 * weight +
        6.25 * height -
        5 * age +
        (_gender == Gender.male ? 5 : -161);
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bmr = _bmr;
    return CalculatorPage(
      title: l.macroCalc,
      children: [
        GenderChoice(
          value: _gender,
          onChanged: (gender) => setState(() => _gender = gender),
        ),
        NumberField(
          controller: _weight,
          label: l.weightField,
          unit: l.kg,
          onChanged: _changed,
        ),
        if (_katch)
          NumberField(
            controller: _leanMass,
            label: l.leanBodyMass,
            unit: l.kg,
            valid: (lean) => lean <= (positive(_weight) ?? double.infinity),
            onChanged: _changed,
          )
        else ...[
          NumberField(
            controller: _height,
            label: l.heightField,
            unit: l.cm,
            onChanged: _changed,
          ),
          NumberField(
            controller: _age,
            label: l.ageField,
            unit: l.yearUnit,
            whole: true,
            onChanged: _changed,
          ),
        ],
        SectionLabel(l.activityLevel),
        _options(l.activityLabels, _activity, (i) => _activity = i),
        SectionLabel(l.goal),
        ChoiceRow(
          options: {for (final g in _Goal.values) g: l.goalLabels[g.name]!},
          value: _goal,
          onChanged: (goal) => setState(() => _goal = goal),
        ),
        SectionLabel(l.proteinPerKg),
        _options(l.proteinLabels, _protein, (i) => _protein = i),
        SectionLabel(l.fatPerKg),
        _options(l.fatLabels, _fat, (i) => _fat = i),
        SectionLabel(l.bmrFormula),
        ChoiceRow(
          options: const {false: 'Mifflin-St Jeor', true: 'Katch-McArdle'},
          value: _katch,
          onChanged: (katch) => setState(() => _katch = katch),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            _katch ? l.katchAccuracy : l.mifflinAccuracy,
            style: const TextStyle(fontSize: 16, color: AppColors.textTertiary),
          ),
        ),
        if (bmr != null) _result(l, bmr),
        CalculatorNotes(notes: [l.carbsNote, l.medicalDisclaimer]),
      ],
    );
  }

  /// Longer labels read better as a list than side by side.
  Widget _options(List<String> labels, int value, void Function(int) pick) =>
      Panel.rows(
        children: [
          for (final (i, label) in labels.indexed)
            Semantics(
              selected: i == value,
              button: true,
              child: ItemRow(
                title: label,
                trailing: i == value
                    ? const Icon(Icons.check, size: 20, color: AppColors.accent)
                    : const SizedBox.shrink(),
                onTap: () => setState(() => pick(i)),
              ),
            ),
        ],
      );

  Widget _result(AppLocalizations l, double bmr) {
    final weight = positive(_weight)!;
    final burned = bmr * _activityFactors[_activity];
    final calories = (burned + _goal.calories).round();
    final protein = (weight * _proteinPerKg[_protein]).round();
    final fat = (weight * _fatPerKg[_fat]).round();
    final carbs = ((calories - protein * 4 - fat * 9) / 4).round().clamp(
      0,
      9999,
    );
    return ResultPanel(
      label: l.targetCalories,
      value: formatNumber(calories),
      unit: l.caloriesPerDay,
      note:
          'BMR ${formatNumber(bmr.round())} · TDEE ${formatNumber(burned.round())}',
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            for (final (label, grams) in [
              (l.protein, protein),
              (l.carbs, carbs),
              (l.fats, fat),
            ])
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    BigNumber(formatNumber(grams), l.gram, size: 20),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: calories <= 0
              ? null
              : () {
                  context.read<FitnessProvider>().updateMacroTargets(
                    calories: calories.toDouble(),
                    protein: protein.toDouble(),
                    carbs: carbs.toDouble(),
                    fat: fat.toDouble(),
                  );
                  showMessage(context, l.macroTargetsUpdated);
                },
          child: Text(l.setAsDailyTargets),
        ),
      ],
    );
  }
}

class BmiCalculatorScreen extends StatefulWidget {
  const BmiCalculatorScreen({super.key});

  @override
  State<BmiCalculatorScreen> createState() => _BmiCalculatorScreenState();
}

class _BmiCalculatorScreenState extends State<BmiCalculatorScreen> {
  final _weight = TextEditingController();
  final _height = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final profile = await DatabaseService().fetchUserProfile();
    if (!mounted) return;
    setState(() {
      if (_weight.text.isEmpty) _weight.text = _typed(profile.weightKg);
      if (_height.text.isEmpty) _height.text = _typed(profile.heightCm);
    });
  }

  @override
  void dispose() {
    _weight.dispose();
    _height.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final weight = positive(_weight);
    final height = positive(_height);
    final bmi = weight == null || height == null
        ? null
        : weight / (height / 100 * height / 100);
    final categories = [
      (label: l.underweight, range: '< 18.5', color: AppColors.info),
      (label: l.normalWeight, range: '18.5 – 24.9', color: AppColors.success),
      (label: l.overweight, range: '25 – 29.9', color: AppColors.warning),
      (label: l.obese, range: '≥ 30', color: AppColors.error),
    ];
    final active = switch (bmi) {
      null => 0,
      < 18.5 => 0,
      < 25 => 1,
      < 30 => 2,
      _ => 3,
    };
    return CalculatorPage(
      title: l.bmiTitle,
      children: [
        NumberField(
          controller: _weight,
          label: l.weightField,
          unit: l.kg,
          onChanged: () => setState(() {}),
        ),
        NumberField(
          controller: _height,
          label: l.heightField,
          unit: l.cm,
          onChanged: () => setState(() {}),
        ),
        if (bmi != null) ...[
          ResultPanel(
            label: l.bodyMassIndex,
            value: bmi.toStringAsFixed(1),
            note: categories[active].label,
            noteColor: categories[active].color,
          ),
          SectionLabel(l.categories),
          CategoryList(categories: categories, active: active),
        ],
        CalculatorNotes(
          notes: [l.bmiDisclaimer, l.medicalDisclaimer],
          sources: l.bmiSource,
          link: (
            label: 'who.int',
            url:
                'https://www.who.int/news-room/fact-sheets/detail/obesity-and-overweight',
          ),
        ),
      ],
    );
  }
}

String _typed(double? value) =>
    value == null ? '' : formatNumber(value, decimals: 1);
