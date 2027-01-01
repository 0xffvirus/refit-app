import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/habit_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/trend_chart.dart';
import '../../widgets/ui.dart';

const _moodIcons = [
  Icons.sentiment_very_dissatisfied_outlined,
  Icons.sentiment_dissatisfied_outlined,
  Icons.sentiment_neutral_outlined,
  Icons.sentiment_satisfied_outlined,
  Icons.sentiment_very_satisfied_outlined,
];

/// Five faces, worst to best. 0 means nothing is chosen.
class MoodPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const MoodPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, icon) in _moodIcons.indexed)
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
            padding: EdgeInsets.zero,
            iconSize: 32,
            isSelected: value == i + 1,
            color: value == i + 1 ? AppColors.accent : AppColors.textTertiary,
            tooltip: l.moodLabels[i + 1],
            icon: Icon(icon),
            onPressed: () => onChanged(i + 1),
          ),
      ],
    );
  }
}

class MoodSleepScreen extends StatefulWidget {
  final DateTime selectedDate;
  const MoodSleepScreen({super.key, required this.selectedDate});

  @override
  State<MoodSleepScreen> createState() => _MoodSleepScreenState();
}

class _MoodSleepScreenState extends State<MoodSleepScreen> {
  // Where the slider is while it is being dragged.
  double? _sleep;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final l = AppLocalizations.of(context);
    final date = widget.selectedDate;
    final log = provider.getDailyLogForDate(date);
    final mood = log?.mood ?? 0;
    final sleep = _sleep ?? log?.sleepHours ?? 0;
    final month = [
      for (final e in provider.allLogs.values)
        if (e.date.year == date.year && e.date.month == date.month) e,
    ];
    final moods = [
      for (final e in month)
        if (e.mood > 0) (e.date, e.mood.toDouble()),
    ];
    final nights = [
      for (final e in month)
        if (e.sleepHours > 0) (e.date, e.sleepHours),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l.moodAndSleep)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          SectionLabel(l.shortDate(date)),
          Panel.rows(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _head(l.mood, mood > 0 ? l.moodLabels[mood] : l.notLogged),
                    const SizedBox(height: 8),
                    MoodPicker(
                      value: mood,
                      onChanged: (m) =>
                          provider.saveDailyLog(date: date, mood: m),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _head(l.sleep, sleep > 0 ? _hours(l, sleep) : l.notLogged),
                    Slider(
                      value: sleep.clamp(0, 14),
                      max: 14,
                      divisions: 28,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      label: _hours(l, sleep),
                      onChanged: (v) => setState(() => _sleep = v),
                      onChangeEnd: (v) async {
                        await provider.saveDailyLog(date: date, sleepHours: v);
                        if (mounted) setState(() => _sleep = null);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          SectionLabel(l.moodChange),
          _chart(
            moods,
            l.logMoodDaily,
            (points) => TrendChart(
              points: points,
              color: AppColors.mood,
              minY: 1,
              maxY: 5,
              height: 140,
              format: (v) => l.moodLabels[v.round()],
            ),
          ),
          SectionLabel(
            l.sleep,
            trailing: nights.isEmpty
                ? null
                : Text(
                    '${l.average}: ${_hours(l, nights.fold(0.0, (a, n) => a + n.$2) / nights.length)}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
          ),
          _chart(
            nights,
            l.logSleepDaily,
            (points) => TrendChart(
              points: points,
              color: AppColors.sleep,
              goal: 8,
              minY: 0,
              maxY: 12,
              format: (v) => _hours(l, v),
            ),
          ),
        ],
      ),
    );
  }

  String _hours(AppLocalizations l, double hours) =>
      l.duration(Duration(minutes: (hours * 60).round()));

  Widget _head(String title, String value) => Row(
    children: [
      Expanded(child: Text(title, style: const TextStyle(fontSize: 18))),
      Text(value, style: const TextStyle(color: AppColors.textSecondary)),
    ],
  );

  Widget _chart(
    List<(DateTime, double)> points,
    String empty,
    Widget Function(List<(DateTime, double)>) chart,
  ) => Panel(
    child: points.isEmpty
        ? Text(empty, style: const TextStyle(color: AppColors.textSecondary))
        : chart(points),
  );
}
