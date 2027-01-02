import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/fitness_week.dart';
import '../../providers/fitness_provider.dart';
import '../../utils/dates.dart';
import '../../widgets/ui.dart';
import 'week_detail_screen.dart';

String weekRange(FitnessWeek week) =>
    '${week.startDate.day}/${week.startDate.month} – ${week.endDate.day}/${week.endDate.month}';

/// Every week with records, newest first.
class WeekListScreen extends StatelessWidget {
  const WeekListScreen({super.key});

  /// Opens the week of any day, to fill in one from before.
  Future<void> _pickWeek(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: addDays(now, 7),
      helpText: l.pickDayHint,
    );
    if (picked == null || !context.mounted) return;
    final week = await context.read<FitnessProvider>().createWeek(picked);
    if (context.mounted) open(context, WeekDetailScreen(week: week));
  }

  Future<void> _delete(BuildContext context, FitnessWeek week) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<FitnessProvider>();
    if (await confirmDelete(
      context,
      title: '${l.deleteWeek} ${weekRange(week)}',
      body: l.deleteWeekConfirm,
    )) {
      await provider.deleteWeek(week.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final weeks = context.watch<FitnessProvider>().weeks;
    final months = <(int, int), List<FitnessWeek>>{};
    for (final w in weeks) {
      (months[(w.startDate.year, w.startDate.month)] ??= []).add(w);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.weeklyRecords),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined, size: 22),
            tooltip: l.pickDate,
            onPressed: () => _pickWeek(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          for (final MapEntry(key: (year, month), value: weeks)
              in months.entries) ...[
            SectionLabel('${l.months[month - 1]} $year'),
            Panel.rows(
              children: [
                for (final week in weeks)
                  ItemRow(
                    title: weekRange(week),
                    onTap: () => open(context, WeekDetailScreen(week: week)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      tooltip: l.deleteWeek,
                      onPressed: () => _delete(context, week),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
