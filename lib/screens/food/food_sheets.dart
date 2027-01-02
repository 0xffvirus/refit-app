import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../services/plus_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../plus/plus_lock.dart';
import '../progress/plan_screen.dart';

/// `32 g protein · 60 g carbs · 12 g fat`, for whatever is known.
String macroLine(AppLocalizations l, Food food) => [
  for (final (grams, name) in [
    (food.protein, l.protein),
    (food.carbs, l.carbs),
    (food.fat, l.fats),
  ])
    '$name ${formatNumber(grams)} ${l.gram}',
].join(' · ');

/// A food that one tap logs: its drawing, name and calories.
class FoodTile extends StatelessWidget {
  final Food food;
  final double size;
  final VoidCallback onTap;

  const FoodTile(this.food, {super.key, this.size = 88, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kcal = '${formatNumber(food.calories)} ${l.kcal}';
    return Pressable(
      label: '${l.log} ${food.name}, $kcal',
      scale: 0.94,
      onTap: onTap,
      child: Column(
        children: [
          ObjectArt(foodArt(food.name), size: size),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              // The serving, "(plate)", is said when it is logged.
              food.name.replaceFirst(RegExp(r'\s*\([^)]*\)$'), ''),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(kcal, style: const TextStyle(fontSize: 17, height: 1.3)),
        ],
      ),
    );
  }
}

/// The meals of the day, one of them chosen.
class MealChoice extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const MealChoice({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final meals = context.read<FoodProvider>().meals;
    return Row(
      children: [
        for (final (i, meal) in meals.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Choice(
              label: l.mealName(meal),
              selected: value == meal,
              onTap: () => onChanged(meal),
            ),
          ),
        ],
      ],
    );
  }
}

/// How much was eaten, and at which meal.
typedef Portion = ({Food food, String meal});

/// Asks how much of [food] was eaten, or changes it for something logged.
class PortionSheet extends StatefulWidget {
  final Food food;
  final String meal;

  /// Portions, or grams for a food per 100 g.
  final double? amount;

  /// Set for something already logged.
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const PortionSheet({
    super.key,
    required this.food,
    required this.meal,
    this.amount,
    this.onDelete,
    this.onEdit,
  });

  @override
  State<PortionSheet> createState() => _PortionSheetState();
}

class _PortionSheetState extends State<PortionSheet> {
  late double _amount =
      widget.amount ??
      (widget.food.per100g ? widget.food.servingGrams ?? 100 : 1);
  late String _meal = widget.meal;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final food = widget.food;
    final result = food.scaled(_amount);
    final kcal = formatNumber(result.calories);
    final grams = food.per100g;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ObjectArt(foodArt(food.name), size: 104),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    child: Text(
                      '$kcal ${l.kcal}',
                      style: const TextStyle(
                        fontSize: 32,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(macroLine(l, result)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wheel(
          min: grams ? 1 : 0.5,
          max: grams ? 1500 : 10,
          step: grams ? 1 : 0.5,
          every: grams ? 10 : 2,
          value: _amount,
          unit: grams ? l.gram : l.portionWord(_amount),
          label: grams ? l.weightInGrams : l.portions,
          onChanged: (v) => setState(() => _amount = v),
        ),
        const SizedBox(height: 12),
        MealChoice(
          value: _meal,
          onChanged: (meal) => setState(() => _meal = meal),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final (icon, label, onTap) in [
              ('trash', l.delete, widget.onDelete),
              ('edit', l.changeNumbers, widget.onEdit),
            ])
              if (onTap != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Pressable(
                    label: label,
                    radius: 28,
                    onTap: () {
                      Navigator.pop(context);
                      onTap();
                    },
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: World.of(context).deep,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Center(child: AppIcon(icon, size: 28)),
                    ),
                  ),
                ),
            Expanded(
              child: BigButton(
                widget.onDelete == null ? l.logKcal(kcal) : l.save,
                onPressed: () =>
                    Navigator.pop(context, (food: result, meal: _meal)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Name and values by hand. Returns the food, or null if cancelled.
class FoodFormSheet extends StatefulWidget {
  final Food? initial;

  /// Filled in when nothing else is known.
  final String? name;
  final String? note;

  const FoodFormSheet({super.key, this.initial, this.name, this.note});

  @override
  State<FoodFormSheet> createState() => _FoodFormSheetState();
}

class _FoodFormSheetState extends State<FoodFormSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.initial?.name ?? widget.name,
  );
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
          Panel.rows(
            children: [
              ItemRow(
                title: l.livePlan,
                subtitle: l.livePlanNote,
                trailing: context.watch<PlusService>().locked
                    ? const PlusMark()
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  open(context, const PlanScreen());
                },
              ),
            ],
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
