import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/fitness_week.dart';
import '../../models/food_entry.dart';
import '../../providers/fitness_provider.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../widgets/ui.dart';
import '../food/food_diary_screen.dart';
import '../food/food_sheets.dart';

class NutritionTab extends StatelessWidget {
  final FitnessWeek week;

  const NutritionTab({super.key, required this.week});

  Future<void> _open(BuildContext context, DateTime date) async {
    final provider = context.read<FitnessProvider>();
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => FoodDiaryScreen(date: date)),
    );
    await provider.loadWeekDetails(week.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<FitnessProvider>();
    final average = provider.weeklyAverageNutrition;
    final today = addDays(DateTime.now(), 0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        SectionLabel(
          l.dailyAverage,
          trailing: TextButton(
            onPressed: () => showSheet<void>(context, const TargetsSheet()),
            child: Text(l.setTargets),
          ),
        ),
        FoodTotals(
          total: Food(
            name: '',
            calories: average['calories']!,
            protein: average['protein']!,
            carbs: average['carbs']!,
            fat: average['fat']!,
          ),
        ),
        const SizedBox(height: 16),
        Panel.rows(
          children: [
            for (var i = 0; i < 7; i++)
              if (addDays(week.startDate, i) case final date
                  when !date.isAfter(today))
                if (provider.getNutritionForDate(date) case final entry)
                  ItemRow(
                    title: l.shortDate(date),
                    subtitle: entry == null
                        ? l.notLogged
                        : macroLine(
                            l,
                            Food(
                              name: '',
                              calories: entry.calories,
                              protein: entry.protein,
                              carbs: entry.carbs,
                              fat: entry.fat,
                            ),
                          ),
                    value: entry == null
                        ? null
                        : '${formatNumber(entry.calories)} ${l.kcal}',
                    onTap: () => _open(context, date),
                  ),
          ],
        ),
      ],
    );
  }
}
