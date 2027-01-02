import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/fitness_week.dart';
import '../../providers/fitness_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../widgets/ui.dart';

class StepsTab extends StatelessWidget {
  final FitnessWeek week;

  const StepsTab({super.key, required this.week});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<FitnessProvider>();
    final today = addDays(DateTime.now(), 0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Panel(
          child: BigNumber(
            formatNumber(provider.weeklyAverageSteps),
            '${l.step} · ${l.dailyAverage}',
          ),
        ),
        const SizedBox(height: 16),
        Panel.rows(
          children: [
            ItemRow(
              title: l.stepDailyGoal,
              value: formatNumber(provider.stepGoal),
              onTap: () async {
                final goal = await askNumber(
                  context,
                  title: l.setStepGoal,
                  unit: l.step,
                  initial: provider.stepGoal,
                  whole: true,
                );
                if (goal != null) await provider.updateStepGoal(goal.toInt());
              },
            ),
            ItemRow(
              title: l.weeklyTotal,
              value: formatNumber(provider.weeklyTotalSteps),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Panel.rows(
          children: [
            for (var i = 0; i < 7; i++)
              if (addDays(week.startDate, i) case final date
                  when !date.isAfter(today))
                _day(context, l, provider, date),
          ],
        ),
      ],
    );
  }

  Widget _day(
    BuildContext context,
    AppLocalizations l,
    FitnessProvider provider,
    DateTime date,
  ) {
    final steps = provider.getStepsForDate(date)?.steps;
    return InkWell(
      onTap: () async {
        final entered = await askNumber(
          context,
          title: '${l.steps} · ${l.shortDate(date)}',
          unit: l.step,
          initial: steps,
          whole: true,
        );
        if (entered != null) await provider.logSteps(date, entered.toInt());
      },
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.shortDate(date),
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                Text(
                  steps == null ? l.notLogged : formatNumber(steps),
                  style: TextStyle(
                    fontFeatures: tabularFigures,
                    color: steps == null ? AppColors.textTertiary : null,
                  ),
                ),
              ],
            ),
            if (steps != null) ...[
              const SizedBox(height: 8),
              ProgressLine(
                steps / provider.stepGoal,
                color: steps >= provider.stepGoal
                    ? AppColors.accent
                    : AppColors.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
