import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/habit_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/habit_icons.dart';
import '../../widgets/ui.dart';

/// One month of habits: how each day went and which habits hold up.
class HabitStatsScreen extends StatelessWidget {
  const HabitStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final l = AppLocalizations.of(context);
    final rate = provider.overallCompletionRate();
    final ranking = provider.habitRanking();
    void month(int step) {
      final d = DateTime(provider.selectedYear, provider.selectedMonth + step);
      provider.setMonth(d.year, d.month);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.statistics)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 22),
                tooltip: l.previousMonth,
                onPressed: () => month(-1),
              ),
              Expanded(
                child: Text(
                  '${l.months[provider.selectedMonth - 1]} ${provider.selectedYear}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 22),
                tooltip: l.nextMonth,
                onPressed: () => month(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BigNumber('${(rate * 100).round()}%', l.completionRate),
                const SizedBox(height: 16),
                _calendar(l, provider),
              ],
            ),
          ),
          if (ranking.isNotEmpty) ...[
            SectionLabel(l.habitRanking),
            Panel.rows(
              children: [
                for (final MapEntry(key: habit, value: share) in ranking)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              habitIcon(habit.icon),
                              size: 20,
                              color: habitColor(habit.color),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(habit.name)),
                            Text(
                              '${(share * 100).round()}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontFeatures: tabularFigures,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ProgressLine(share, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _calendar(AppLocalizations l, HabitProvider provider) {
    final first = DateTime(provider.selectedYear, provider.selectedMonth);
    final blank = first.weekday % 7;
    return Column(
      children: [
        Row(
          children: [
            for (final d in l.weekdaysShort)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    d,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (var i = 0; i < blank; i++) const SizedBox.shrink(),
            for (var day = 1; day <= provider.daysInMonth; day++)
              _day(l, provider, addDays(first, day - 1)),
          ],
        ),
      ],
    );
  }

  Widget _day(AppLocalizations l, HabitProvider provider, DateTime date) {
    final rate = provider.dailyCompletionRate(date.day);
    final isToday = isSameDay(date, provider.today);
    return Semantics(
      label: '${date.day}: ${(rate * 100).round()}%',
      excludeSemantics: true,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: rate > 0
              ? AppColors.accent.withValues(alpha: 0.12 + rate * 0.88)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: isToday
              ? Border.all(color: AppColors.textPrimary, width: 2)
              : null,
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontSize: 13,
            color: rate > 0.45
                ? AppColors.background
                : date.isAfter(provider.today)
                ? AppColors.textTertiary
                : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
