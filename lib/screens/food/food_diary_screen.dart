import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../widgets/ui.dart';
import 'add_food_screen.dart';
import 'food_sheets.dart';

/// What was eaten on one day, by meal.
class FoodDiaryScreen extends StatefulWidget {
  final DateTime? date;

  const FoodDiaryScreen({super.key, this.date});

  @override
  State<FoodDiaryScreen> createState() => _FoodDiaryScreenState();
}

class _FoodDiaryScreenState extends State<FoodDiaryScreen> {
  late final FoodProvider _food = context.read<FoodProvider>();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _food.setDate(widget.date));
  }

  @override
  void dispose() {
    // The Today screen shows the same provider, so leave it on today.
    Future.microtask(() => _food.setDate(null));
    super.dispose();
  }

  Future<void> _edit(FoodEntry entry) async {
    final food = await showSheet<Food>(
      context,
      FoodFormSheet(
        initial: Food(
          name: entry.name,
          calories: entry.calories,
          protein: entry.protein,
          carbs: entry.carbs,
          fat: entry.fat,
        ),
        onDelete: () => _remove(entry),
      ),
    );
    if (food != null) await _food.update(entry, food);
  }

  Future<void> _remove(FoodEntry entry) async {
    await _food.remove(entry);
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    showMessage(
      context,
      l.removed(entry.name.isEmpty ? l.earlierTotal : entry.name),
      onUndo: () => _food.restore([entry]),
    );
  }

  Future<void> _copyYesterday() async {
    final l = AppLocalizations.of(context);
    final n = await _food.copyYesterday();
    if (!mounted) return;
    showMessage(context, n == 0 ? l.nothingYesterday : l.foodsAdded(n));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final food = context.watch<FoodProvider>();
    final date = food.date;
    final isToday = isSameDay(date, food.today);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.foodDiary),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune, size: 22),
            tooltip: l.setTargets,
            onPressed: () => showSheet<void>(context, const TargetsSheet()),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.addFood,
        onPressed: () => open(context, const AddFoodScreen()),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 22),
                tooltip: l.previousDay,
                onPressed: () => food.setDate(addDays(date, -1)),
              ),
              Expanded(
                child: Text(
                  isToday ? l.today : l.shortDate(date),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 22),
                tooltip: l.nextDay,
                onPressed: isToday
                    ? null
                    : () => food.setDate(addDays(date, 1)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FoodTotals(total: food.total),
          for (final meal in food.meals) _meal(l, food, meal),
          if (food.entries.isEmpty) ...[
            const SizedBox(height: 24),
            SoftButton(
              l.copyYesterday,
              icon: Icons.content_copy_outlined,
              onPressed: _copyYesterday,
            ),
          ],
        ],
      ),
    );
  }

  Widget _meal(AppLocalizations l, FoodProvider food, String meal) {
    final entries = [
      for (final e in food.entries)
        if (e.meal == meal) e,
    ];
    final kcal = entries.fold<double>(0, (sum, e) => sum + e.calories);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          kcal > 0
              ? '${l.mealName(meal)} · ${formatNumber(kcal)} ${l.kcal}'
              : l.mealName(meal),
          trailing: IconButton(
            icon: const Icon(Icons.add, size: 20),
            tooltip: '${l.addFood}: ${l.mealName(meal)}',
            onPressed: () => open(context, AddFoodScreen(meal: meal)),
          ),
        ),
        if (entries.isNotEmpty)
          Panel.rows(
            children: [
              for (final e in entries)
                Dismissible(
                  key: ValueKey(e.id),
                  direction: DismissDirection.endToStart,
                  background: const DeleteBackground(),
                  onDismissed: (_) => _remove(e),
                  child: ItemRow(
                    title: e.name.isEmpty ? l.earlierTotal : e.name,
                    value: formatNumber(e.calories),
                    onTap: () => _edit(e),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// The day's calories and macros, against the targets when there are any.
class FoodTotals extends StatelessWidget {
  final Food total;
  final VoidCallback? onTap;

  const FoodTotals({super.key, required this.total, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final targets = context.watch<FitnessProvider>().macroTargets;
    final target = targets['calories'] ?? 0;

    Widget macro(String label, double grams, double goal) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            '${formatNumber(grams)} ${l.gram}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              fontFeatures: tabularFigures,
            ),
          ),
          if (goal > 0) ...[
            const SizedBox(height: 4),
            ProgressLine(grams / goal, color: AppColors.textSecondary),
            const SizedBox(height: 4),
            Text(
              l.ofTarget(formatNumber(goal)),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );

    return Panel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigNumber(
            formatNumber(total.calories),
            target > 0
                ? '${l.ofTarget(formatNumber(target))} ${l.kcal}'
                : l.kcal,
            size: 32,
          ),
          if (target > 0) ...[
            const SizedBox(height: 8),
            ProgressLine(total.calories / target, color: AppColors.food),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              macro(l.protein, total.protein, targets['protein'] ?? 0),
              const SizedBox(width: 16),
              macro(l.carbs, total.carbs, targets['carbs'] ?? 0),
              const SizedBox(width: 16),
              macro(l.fats, total.fat, targets['fat'] ?? 0),
            ],
          ),
        ],
      ),
    );
  }
}
