import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../services/parts.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/progress.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import 'progress_screen.dart';
import 'week_columns.dart';
import 'week_screen.dart';

/// Asks for the steps of [date], with the way back.
Future<void> enterSteps(BuildContext context, DateTime date, int now) async {
  final l = AppLocalizations.of(context);
  final fitness = context.read<FitnessProvider>();
  final steps = await askNumber(
    context,
    title: l.steps,
    unit: l.step,
    initial: now > 0 ? now : null,
    whole: true,
    max: 200000,
  );
  if (steps == null) return;
  final undo = await fitness.logSteps(date, steps.toInt());
  if (!context.mounted) return;
  showMessage(
    context,
    l.saved('${formatNumber(steps)} ${l.step}'),
    onUndo: undo,
  );
}

/// He is on his way to the flag, as far as the steps go.
class StepsStory extends StatefulWidget {
  final Map<String, double> steps;

  const StepsStory(this.steps, {super.key});

  @override
  State<StepsStory> createState() => _StepsStoryState();
}

class _StepsStoryState extends State<StepsStory> {
  /// About how many steps a minute of walking has.
  static const _pace = 100;

  final _pet = Pet(x: 0, y: 0, shadow: false, instead: 'shoes');
  int? _at;

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  Future<void> _changeGoal(AppLocalizations l, FitnessProvider fitness) async {
    final now = DateTime.now();
    final usual = averageBetween(
      widget.steps,
      addDays(now, -28),
      addDays(now, -1),
    );
    final goal = await askWheel(
      context,
      title: l.stepsADay,
      unit: l.step,
      min: 1000,
      max: 40000,
      step: 500,
      every: 10,
      value: fitness.stepGoal.toDouble(),
      note: usual == null
          ? null
          : l.usualSteps(formatNumber((usual / 100).round() * 100)),
      world: World.wine,
    );
    if (goal == null) return;
    final undo = await fitness.updateStepGoal(goal.round());
    if (!mounted) return;
    showMessage(
      context,
      l.goalIs('${formatNumber(goal)} ${l.step}'),
      onUndo: undo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fitness = context.watch<FitnessProvider>();
    final now = addDays(DateTime.now(), 0);
    final sunday = sundayOf(now);
    final today = now.weekday % 7;
    final at = _at ?? today;
    final date = addDays(sunday, at);
    final goal = fitness.stepGoal;
    final values = [
      for (var i = 0; i < 7; i++) widget.steps[dateKey(addDays(sunday, i))],
    ];
    final steps = (values[at] ?? 0).round();
    final left = goal - steps;
    final day = l.onDay(date, today: at == today);
    String words(int i) => '${formatNumber(values[i] ?? 0)} ${l.step}';

    _pet.keep(
      at == today && left > 0 && steps > 0 ? Habitually.run : Habitually.sit,
    );
    return Story(
      World.wine,
      title: at != today
          ? words(at)
          : left > 0
          ? l.stepsToGo(formatNumber(left))
          : l.stepGoalReached,
      note: at != today
          ? day
          : l.listed([
              l.valueDay(formatNumber(steps), day),
              if (left > 0) l.walkLeft(max(1, (left / _pace).round())),
            ]),
      words: 0.27,
      buttons: [
        (l.changeGoal, () => _changeGoal(l, fitness)),
        (l.enterSteps, () => enterSteps(context, date, steps)),
        // Its way in is the story of habits.
        if (!context.watch<Parts>().shows(AppPart.habits))
          (l.yourWeek, () => open(context, const WeekScreen())),
      ],
      drawing: (_) => Column(
        children: [
          Expanded(flex: 2, child: _path(steps / goal)),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: WeekColumns(
                sunday: sunday,
                values: values,
                goal: goal.toDouble(),
                goalLabel: formatNumber(goal),
                selected: at,
                onSelect: (i) => setState(() => _at = i),
                say: (i) => l.valueDay(
                  words(i),
                  l.onDay(addDays(sunday, i), today: i == today),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _path(double share) => LayoutBuilder(
    builder: (context, box) {
      final p = share.clamp(0.0, 1.0);
      const start = 64.0;
      final x = start + p * (box.maxWidth - start - 84);
      _pet
        ..x = x
        ..y = box.maxHeight - 26
        ..scale = min(0.6, (box.maxHeight - 26) / 290);
      return CustomPaint(
        painter: _PathPainter(
          World.of(context),
          x / box.maxWidth,
          mirror: Directionality.of(context) == TextDirection.rtl,
        ),
        child: PetView(_pet),
      );
    },
  );
}

/// The ground, what is behind him, and the flag.
class _PathPainter extends CustomPainter {
  final World world;
  final double at;
  final bool mirror;

  const _PathPainter(this.world, this.at, {required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final w = size.width, y = size.height - 24;
    void line(double to, Color color) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(18, y, to, y + 10),
        const Radius.circular(5),
      ),
      Paint()..color = color,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, y + 3, w, size.height),
      Paint()..color = world.deep,
    );
    line(w - 36, world.deeper);
    line(at * w, world.pet);
    final top = max(0.0, y - 92);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(w - 44, top, w - 37, y + 4),
          const Radius.circular(3.5),
        ),
        Paint()..color = world.ink,
      )
      ..drawPath(
        Path()
          ..moveTo(w - 37, top + 2)
          ..lineTo(w - 4, top + 2)
          ..lineTo(w - 13, top + 17)
          ..lineTo(w - 4, top + 32)
          ..lineTo(w - 37, top + 32)
          ..close(),
        Paint()..color = world.pet,
      );
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.at != at || old.world != world || old.mirror != mirror;
}
