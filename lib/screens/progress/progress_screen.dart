import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/database_service.dart';
import '../../services/plus_service.dart';
import '../../services/refit_ai.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/progress.dart';
import '../../utils/request_sequencer.dart';
import '../../widgets/trend_chart.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_grid_screen.dart';
import '../plus/ai_consent.dart';
import '../settings/settings_screen.dart';
import 'photo_compare_screen.dart';

typedef _Data = ({
  Map<String, double> weight,
  Map<String, double> calories,
  Map<String, double> water,
  Map<String, double> steps,
});

/// Where things are heading: weight over months and this week against last.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _loads = RequestSequencer();
  int _months = 3;
  _Data? _data;
  String? _summary;
  bool _writing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Anything logged elsewhere may change what is shown here.
    context.watch<FitnessProvider>();
    context.watch<FoodProvider>();
    context.watch<WaterProvider>();
    _load();
  }

  Future<void> _load() async {
    final token = _loads.next();
    final db = DatabaseService();
    final to = addDays(DateTime.now(), 0);
    final year = addDays(to, -365);
    final recent = addDays(to, -90);
    final [weight, calories, water, steps] = await Future.wait([
      db.fetchDailyValues('weight_entries', 'weight', year, to),
      db.fetchDailyValues('nutrition_entries', 'calories', recent, to),
      db.fetchDailyValues('water_entries', 'amount_ml', recent, to),
      db.fetchDailyValues('step_entries', 'steps', recent, to),
    ]);
    if (!mounted || !_loads.isCurrent(token)) return;
    setState(
      () => _data = (
        weight: weight,
        calories: calories,
        water: water,
        steps: steps,
      ),
    );
  }

  Future<void> _summarize(Map<String, String> numbers) async {
    final l = AppLocalizations.of(context);
    if (!await agreedToSend(
      context,
      what: 'week',
      explanation: l.aiConsentWeekBody,
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _writing = true);
    try {
      final summary = await RefitAi().summarizeWeek(
        numbers,
        arabic: l.isArabic,
      );
      if (mounted) setState(() => _summary = summary);
    } on AiException catch (e) {
      if (mounted) showAiProblem(context, e.problem);
    } finally {
      if (mounted) setState(() => _writing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = _data;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.progressTab),
        actions: [
          IconButton(
            tooltip: l.settings,
            icon: const AppIcon(
              'settings',
              size: 26,
              color: AppColors.textPrimary,
            ),
            onPressed: () => open(context, const SettingsScreen()),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: data == null
          ? const SizedBox.shrink()
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                32 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                SectionLabel(l.weightTrend),
                _weight(l, data.weight),
                SectionLabel(l.thisWeek),
                _week(l, data),
                SectionLabel(l.whatWeNoticed),
                _pattern(l, data),
                const SizedBox(height: 16),
                Panel.rows(
                  children: [
                    ItemRow(
                      icon: Icons.calendar_month_outlined,
                      title: l.habitsByMonth,
                      onTap: () =>
                          open(context, const HabitGridScreen(month: true)),
                    ),
                    ItemRow(
                      icon: Icons.compare_outlined,
                      title: l.comparePhotos,
                      subtitle: l.comparePhotosDesc,
                      onTap: () => open(context, const PhotoCompareScreen()),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _weight(AppLocalizations l, Map<String, double> weight) {
    final from = dateKey(
      _months == 12
          ? addDays(DateTime.now(), -365)
          : addDays(DateTime.now(), -30 * _months),
    );
    final points = [
      for (final MapEntry(:key, :value) in weight.entries)
        if (key.compareTo(from) >= 0) (DateTime.parse(key), value),
    ];
    final change = points.length < 2 ? 0.0 : points.last.$2 - points.first.$2;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final (i, (months, label)) in [
                (1, l.month1),
                (3, l.months3),
                (12, l.year1),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Choice(
                    label: label,
                    selected: _months == months,
                    onTap: () => setState(() => _months = months),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (points.length < 2)
            Text(
              l.weightTrendEmpty,
              style: const TextStyle(color: AppColors.textSecondary),
            )
          else ...[
            BigNumber(
              formatNumber(points.last.$2, decimals: 1),
              '${l.kg} · ${signed(change, decimals: 1)} ${l.sinceDate(l.longDate(points.first.$1))}',
              size: 32,
            ),
            const SizedBox(height: 16),
            TrendChart(
              points: points,
              height: 200,
              format: (v) => '${formatNumber(v, decimals: 1)} ${l.kg}',
            ),
          ],
        ],
      ),
    );
  }

  Widget _week(AppLocalizations l, _Data data) {
    final habits = context.watch<HabitProvider>();
    final today = addDays(DateTime.now(), 0);
    final sunday = sundayOf(today);
    // Today is still going, so it would pull this week's average down.
    final yesterday = addDays(today, -1);
    (double?, double?) both(Map<String, double> values) => (
      averageBetween(values, sunday, yesterday),
      averageBetween(values, addDays(sunday, -7), addDays(sunday, -1)),
    );
    final sleep = {
      for (final MapEntry(:key, :value) in habits.allLogs.entries)
        if (value.sleepHours > 0) key: value.sleepHours,
    };
    final done = {
      for (var i = 0; i < 14; i++)
        if (addDays(sunday, i - 7) case final d
            when !d.isAfter(today) && habits.habitsFor(d).isNotEmpty)
          dateKey(d):
              habits.completedCountForDate(d) / habits.habitsFor(d).length,
    };

    final rows = [
      (l.habitsDone, both(done), (double v) => '${(v * 100).round()}%'),
      (l.sleep, both(sleep), (double v) => _hours(l, v)),
      (l.steps, both(data.steps), (double v) => formatNumber(v)),
      (l.water, both(data.water), (double v) => '${formatNumber(v)} ${l.ml}'),
      (
        l.calories,
        both(data.calories),
        (double v) => '${formatNumber(v)} ${l.kcal}',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel.rows(
          children: [
            for (final (label, (current, before), show) in rows)
              ItemRow(
                title: label,
                subtitle: before == null
                    ? null
                    : '${l.lastWeek}: ${show(before)}',
                value: current == null ? '–' : show(current),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            l.dailyAverageNote,
            style: const TextStyle(fontSize: 16, color: AppColors.textTertiary),
          ),
        ),
        if (context.watch<PlusService>().hasAi &&
            rows.any((r) => r.$2.$1 != null)) ...[
          const SizedBox(height: 16),
          if (_summary case final summary?)
            Panel(child: Text(summary))
          else
            SoftButton(
              _writing ? l.writing : l.writeSummary,
              icon: Icons.notes_outlined,
              onPressed: _writing
                  ? null
                  : () => _summarize({
                      for (final (label, (current, before), show) in rows) ...{
                        if (current != null)
                          '$label (${l.thisWeek})': show(current),
                        if (before != null)
                          '$label (${l.lastWeek})': show(before),
                      },
                    }),
            ),
        ],
      ],
    );
  }

  Widget _pattern(AppLocalizations l, _Data data) {
    final sleep = {
      for (final MapEntry(:key, :value)
          in context.watch<HabitProvider>().allLogs.entries)
        key: value.sleepHours,
    };
    final difference = sleepAfterActiveDays(data.steps, sleep);
    return Panel(
      child: Text(switch (difference) {
        null => l.patternNeedsData(nightsToCompare),
        0 => l.noPattern,
        > 0 => l.moreSleepOnActiveDays(_hours(l, difference)),
        _ => l.lessSleepOnActiveDays(_hours(l, -difference)),
      }),
    );
  }

  String _hours(AppLocalizations l, double hours) =>
      l.duration(Duration(minutes: (hours * 60).round()));
}
