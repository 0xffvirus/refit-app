import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../providers/fitness_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/number_input.dart';
import '../../widgets/ui.dart';

/// `32 g protein · 60 g carbs · 12 g fat`, for whatever is known.
String macroLine(AppLocalizations l, Food food) => [
  for (final (grams, name) in [
    (food.protein, l.protein),
    (food.carbs, l.carbs),
    (food.fat, l.fats),
  ])
    '$name ${formatNumber(grams)} ${l.gram}',
].join(' · ');

Future<T?> showSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: child,
        ),
      ),
    );

/// Asks how much of [food] was eaten. Returns the food for that amount.
class PortionSheet extends StatefulWidget {
  final Food food;

  const PortionSheet({super.key, required this.food});

  @override
  State<PortionSheet> createState() => _PortionSheetState();
}

class _PortionSheetState extends State<PortionSheet> {
  late final _amount = TextEditingController(
    text: formatNumber(
      widget.food.per100g ? widget.food.servingGrams ?? 100 : 1,
      decimals: 1,
    ).replaceAll(',', ''),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final food = widget.food;
    final amount = parseNumber(_amount.text);
    final result = amount == null || amount <= 0 ? null : food.scaled(amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(food.name, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        TextField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [numberInputFormatter],
          decoration: InputDecoration(
            labelText: food.per100g ? l.weightInGrams : l.portions,
            errorText: result == null ? l.invalidNumber : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (i, quick)
                in (food.per100g
                        ? [50.0, 100.0, 150.0, 200.0]
                        : [0.5, 1.0, 1.5, 2.0])
                    .indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Choice(
                  label: formatNumber(quick, decimals: 1),
                  selected: amount == quick,
                  onTap: () => setState(
                    () => _amount.text = formatNumber(quick, decimals: 1),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        BigNumber(formatNumber(result?.calories ?? 0), l.kcal),
        Text(
          macroLine(l, result ?? food.scaled(0)),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: result == null
              ? null
              : () => Navigator.pop(context, result),
          child: Text(l.add),
        ),
      ],
    );
  }
}

/// Name and values by hand. Returns the food, or null if cancelled.
class FoodFormSheet extends StatefulWidget {
  final Food? initial;
  final String? note;
  final VoidCallback? onDelete;

  const FoodFormSheet({super.key, this.initial, this.note, this.onDelete});

  @override
  State<FoodFormSheet> createState() => _FoodFormSheetState();
}

class _FoodFormSheetState extends State<FoodFormSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _calories = _number(widget.initial?.calories);
  late final _protein = _number(widget.initial?.protein);
  late final _carbs = _number(widget.initial?.carbs);
  late final _fat = _number(widget.initial?.fat);

  static TextEditingController _number(double? value) => TextEditingController(
    text: value == null
        ? ''
        : formatNumber(value, decimals: 1).replaceAll(',', ''),
  );

  @override
  void dispose() {
    for (final c in [_name, _calories, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      Food(
        name: _name.text.trim(),
        calories: parseNumber(_calories.text)!,
        protein: parseNumber(_protein.text) ?? 0,
        carbs: parseNumber(_carbs.text) ?? 0,
        fat: parseNumber(_fat.text) ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget field(
      TextEditingController controller,
      String label, {
      bool required = false,
    }) => TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [numberInputFormatter],
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (v) => parseNumber(v ?? '') == null ? l.invalidNumber : null
          : optionalNumberValidator(l),
    );

    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.note != null) ...[
            Text(
              widget.note!,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _name,
            autofocus: widget.initial == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l.foodName),
            validator: (v) =>
                v == null || v.trim().isEmpty ? l.requiredField : null,
          ),
          const SizedBox(height: 8),
          field(_calories, l.calories, required: true),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: field(_protein, l.protein)),
              const SizedBox(width: 8),
              Expanded(child: field(_carbs, l.carbs)),
              const SizedBox(width: 8),
              Expanded(child: field(_fat, l.fats)),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: Text(l.save)),
          if (widget.onDelete != null)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onDelete!();
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                minimumSize: const Size(0, 48),
              ),
              child: Text(l.delete),
            ),
        ],
      ),
    );
  }
}

/// Daily calories and macros, which hold for every week.
class TargetsSheet extends StatefulWidget {
  const TargetsSheet({super.key});

  @override
  State<TargetsSheet> createState() => _TargetsSheetState();
}

class _TargetsSheetState extends State<TargetsSheet> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields = {
    for (final MapEntry(:key, :value)
        in context.read<FitnessProvider>().macroTargets.entries)
      key: TextEditingController(
        text: value > 0 ? value.toStringAsFixed(0) : '',
      ),
  };

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    double value(String key) => parseNumber(_fields[key]!.text) ?? 0;
    await context.read<FitnessProvider>().updateMacroTargets(
      calories: value('calories'),
      protein: value('protein'),
      carbs: value('carbs'),
      fat: value('fat'),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.dailyTargets, style: Theme.of(context).textTheme.titleMedium),
          Text(
            l.macroTargetsNote,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          for (final (key, label) in [
            ('calories', l.caloriesField),
            ('protein', l.proteinGrams),
            ('carbs', l.carbsGrams),
            ('fat', l.fatsGrams),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextFormField(
                controller: _fields[key],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [numberInputFormatter],
                decoration: InputDecoration(labelText: label),
                validator: optionalNumberValidator(l),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _save, child: Text(l.save)),
        ],
      ),
    );
  }
}
