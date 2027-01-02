import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'progress_screen.dart';
import 'week_columns.dart';
import 'week_screen.dart';

/// Water or food over this week, against its goal.
class IntakeStory extends StatefulWidget {
  final World world;
  final Map<String, double> days;
  final double goal;
  final String unit;

  /// Where it is logged.
  final Widget log;

  const IntakeStory(
    this.world, {
    super.key,
    required this.days,
    required this.goal,
    required this.unit,
    required this.log,
  });

  @override
  State<IntakeStory> createState() => _IntakeStoryState();
}

class _IntakeStoryState extends State<IntakeStory> {
  int? _at;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    final sunday = sundayOf(now);
    final today = now.weekday % 7;
    final at = _at ?? today;
    final goal = widget.goal > 0 ? widget.goal : null;
    final values = [
      for (var i = 0; i < 7; i++) widget.days[dateKey(addDays(sunday, i))],
    ];
    String amount(double value) => '${formatNumber(value)} ${widget.unit}';
    String say(int i) => l.valueDay(
      amount(values[i] ?? 0),
      l.onDay(addDays(sunday, i), today: i == today),
    );
    return Story(
      widget.world,
      title: say(at),
      note: goal == null ? '' : l.goalIs(amount(goal)),
      buttons: [
        (l.log, () => open(context, widget.log)),
        (l.yourWeek, () => open(context, const WeekScreen())),
      ],
      drawing: (_) => Padding(
        // The goal is written over its line.
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: WeekColumns(
          sunday: sunday,
          values: values,
          goal: goal,
          goalLabel: goal == null ? null : formatNumber(goal),
          selected: at,
          onSelect: (i) => setState(() => _at = i),
          say: say,
        ),
      ),
    );
  }
}
