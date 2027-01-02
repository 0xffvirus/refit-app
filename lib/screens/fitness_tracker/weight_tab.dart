import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/fitness_week.dart';
import '../../providers/fitness_provider.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../widgets/trend_chart.dart';
import '../../widgets/ui.dart';

class WeightTab extends StatelessWidget {
  final FitnessWeek week;

  const WeightTab({super.key, required this.week});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<FitnessProvider>();
    final entries = provider.weightEntries;
    final today = addDays(DateTime.now(), 0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (entries.isNotEmpty) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BigNumber(
                  formatNumber(provider.weeklyAverageWeight, decimals: 1),
                  '${l.kg} · ${l.weeklyAverage}',
                ),
                if (entries.length > 1) ...[
                  const SizedBox(height: 16),
                  TrendChart(
                    points: [for (final e in entries) (e.date, e.weight)],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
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
    final weight = provider.getWeightForDate(date)?.weight;
    return ItemRow(
      title: l.shortDate(date),
      subtitle: weight == null ? l.notLogged : null,
      value: weight == null
          ? null
          : '${formatNumber(weight, decimals: 1)} ${l.kg}',
      onTap: () async {
        final kg = await askNumber(
          context,
          title: '${l.weight} · ${l.shortDate(date)}',
          unit: l.kg,
          initial: weight ?? provider.latestWeight?.weight,
        );
        if (kg != null) {
          await provider.saveWeightEntry(
            weekId: week.id,
            date: date,
            weight: kg,
          );
        }
      },
    );
  }
}
