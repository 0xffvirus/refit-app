import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../models/daily_log.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/fasting_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../widgets/habit_row.dart';
import '../../widgets/ui.dart';
import '../fasting/fasting_screen.dart';
import '../fitness_tracker/workout_screen.dart';
import '../food/add_food_screen.dart';
import '../food/food_diary_screen.dart';
import '../habit_tracker/habit_editor_screen.dart';
import '../habit_tracker/habit_grid_screen.dart';
import '../habit_tracker/mood_sleep_screen.dart';
import '../water_tracker/water_tracking_screen.dart';
import 'day_line.dart';

/// Everything about today, and the quickest way to log any of it.
class TodayScreen extends StatefulWidget {
  final DateTime Function() clock;

  const TodayScreen({super.key, this.clock = DateTime.now});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  static const _promptKey = 'ramadan_prompt_dismissed';

  late final Timer _minute;
  bool _showRamadan = false;

  @override
  void initState() {
    super.initState();
    _minute = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
    _checkRamadan();
  }

  @override
  void dispose() {
    _minute.cancel();
    super.dispose();
  }

  /// Offers fasting mode once a year, shortly before Ramadan.
  Future<void> _checkRamadan() async {
    final now = widget.clock();
    if (!FastingService.ramadanIsNear(now)) return;
    final prefs = await SharedPreferences.getInstance();
    final last = DateTime.tryParse(prefs.getString(_promptKey) ?? '');
    if (!mounted || last != null && now.difference(last).inDays < 60) return;
    setState(() => _showRamadan = true);
  }

  Future<void> _dismissRamadan() async {
    setState(() => _showRamadan = false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_promptKey, dateKey(widget.clock()));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fasting = context.watch<FastingService>();
    final now = widget.clock();
    final today = fasting.dayOf(now);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(
                    text: l.weekdays[today.weekday % 7],
                    children: [
                      TextSpan(
                        text: '  ${l.longDate(today)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
            ),
            if (_showRamadan && !fasting.enabled) ...[
              const SizedBox(height: 16),
              _ramadanPrompt(l),
            ],
            const SizedBox(height: 16),
            _DayPanel(now: now),
            _habits(l, today),
            SectionLabel(l.log),
            _logRows(l, today),
          ],
        ),
      ),
    );
  }

  Widget _ramadanPrompt(AppLocalizations l) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.ramadanNear, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          l.ramadanNearBody,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SoftButton(
              l.setUp,
              onPressed: () => open(context, const FastingScreen()),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: _dismissRamadan, child: Text(l.notNow)),
          ],
        ),
      ],
    ),
  );

  Widget _habits(AppLocalizations l, DateTime today) {
    final provider = context.watch<HabitProvider>();
    final due = provider.habitsFor(today);
    final none = provider.habits.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          none
              ? l.pickToStart
              : '${l.habits} · ${l.doneOf(provider.completedCountForDate(today), due.length)}',
          trailing: none
              ? null
              : _Link(
                  l.allHabits,
                  () => open(context, const HabitGridScreen()),
                ),
        ),
        if (none)
          HabitIdeas(onOwn: () => open(context, const HabitEditorScreen()))
        else if (due.isEmpty)
          Panel(
            child: Text(
              l.nothingDueToday,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          Panel.rows(
            children: [
              for (final habit in due)
                HabitRow(key: ValueKey(habit.id), habit: habit, date: today),
            ],
          ),
      ],
    );
  }

  Widget _logRows(AppLocalizations l, DateTime today) {
    final fitness = context.watch<FitnessProvider>();
    final habits = context.watch<HabitProvider>();
    final workouts = context.watch<WorkoutProvider>();
    final weight = fitness.latestWeight;
    final log = habits.getDailyLogForDate(today);
    // Weight and steps come from the calendar day, like Apple Health's.
    final date = addDays(widget.clock(), 0);

    return Panel.rows(
      children: [
        ItemRow(
          icon: Icons.fitness_center_outlined,
          title: l.workout,
          subtitle: workouts.active == null
              ? null
              : l.setCount(workouts.setsOf(workouts.active!.id).length),
          trailing: Text(
            workouts.active == null ? l.start : l.resume,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          onTap: () async {
            final workout = await workouts.start();
            if (mounted) open(context, WorkoutScreen(workoutId: workout.id));
          },
        ),
        ItemRow(
          icon: Icons.monitor_weight_outlined,
          title: l.weight,
          subtitle: weight == null || isSameDay(weight.date, date)
              ? null
              : l.asOf(l.longDate(weight.date)),
          value: weight == null
              ? null
              : '${formatNumber(weight.weight, decimals: 1)} ${l.kg}',
          onTap: () async {
            final kg = await askNumber(
              context,
              title: l.weight,
              unit: l.kg,
              initial: weight?.weight,
            );
            if (kg != null) await fitness.logWeight(date, kg);
          },
        ),
        ItemRow(
          icon: Icons.directions_walk_outlined,
          title: l.steps,
          subtitle: l.ofTarget(formatNumber(fitness.stepGoal)),
          value: formatNumber(fitness.todaySteps),
          onTap: () async {
            final steps = await askNumber(
              context,
              title: l.steps,
              unit: l.step,
              initial: fitness.todaySteps > 0 ? fitness.todaySteps : null,
              whole: true,
            );
            if (steps != null) await fitness.logSteps(date, steps.toInt());
          },
        ),
        ItemRow(
          icon: Icons.bedtime_outlined,
          title: l.sleep,
          value: log == null || log.sleepHours == 0
              ? null
              : l.duration(Duration(minutes: (log.sleepHours * 60).round())),
          onTap: () async {
            final hours = await askNumber(
              context,
              title: l.sleepHours,
              unit: l.hour,
              initial: log == null || log.sleepHours == 0
                  ? null
                  : log.sleepHours,
              max: 24,
            );
            if (hours != null) {
              await habits.saveDailyLog(date: today, sleepHours: hours);
            }
          },
        ),
        _moodRow(l, habits, log, today),
      ],
    );
  }

  Widget _moodRow(
    AppLocalizations l,
    HabitProvider habits,
    DailyLog? log,
    DateTime today,
  ) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 4, 6),
    child: Row(
      children: [
        const Icon(
          Icons.sentiment_satisfied_outlined,
          size: 20,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(l.mood, style: const TextStyle(fontSize: 15))),
        MoodPicker(
          value: log?.mood ?? 0,
          onChanged: (mood) => habits.saveDailyLog(date: today, mood: mood),
        ),
      ],
    ),
  );
}

class _Link extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _Link(this.text, this.onTap);

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
    child: Text(text),
  );
}

/// Water and food so far, with the day line between them.
class _DayPanel extends StatelessWidget {
  final DateTime now;

  const _DayPanel({required this.now});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final food = context.watch<FoodProvider>();
    final targets = context.watch<FitnessProvider>().macroTargets;
    final target = targets['calories'] ?? 0;
    final phase = FastingService.instance.phaseAt(now);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (phase != null) ...[
            _FastCountdown(phase: phase, now: now),
            const SizedBox(height: 16),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Figure(
                  color: AppColors.water,
                  label: l.water,
                  value: formatNumber(water.totalMl),
                  unit: l.ml,
                  note: l.ofTarget(formatNumber(water.dailyGoalMl)),
                  onTap: () => open(context, const WaterTrackingScreen()),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _Figure(
                  color: AppColors.food,
                  label: l.food,
                  value: formatNumber(food.total.calories),
                  unit: l.kcal,
                  note: target > 0
                      ? l.ofTarget(formatNumber(target))
                      : '${l.protein} ${formatNumber(food.total.protein)} ${l.gram}',
                  onTap: () => open(context, const FoodDiaryScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DayLine(now: now),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final ml in const [200, 330]) ...[
                Expanded(
                  child: Semantics(
                    label: l.addMl(ml),
                    excludeSemantics: true,
                    button: true,
                    onTap: () => _addWater(context, ml),
                    child: SoftButton(
                      signed(ml),
                      onPressed: () => _addWater(context, ml),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SoftButton(
                  l.addFood,
                  icon: Icons.add,
                  onPressed: () => open(context, const AddFoodScreen()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _addWater(BuildContext context, int ml) async {
    final water = context.read<WaterProvider>();
    await water.addWater(ml);
    if (!context.mounted) return;
    final added = water.entries.firstOrNull;
    showMessage(
      context,
      AppLocalizations.of(context).mlAmount(ml),
      onUndo: added == null ? null : () => water.removeEntry(added.id),
    );
  }
}

class _Figure extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  final String unit;
  final String note;
  final VoidCallback onTap;

  const _Figure({
    required this.color,
    required this.label,
    required this.value,
    required this.unit,
    required this.note,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ],
        ),
        FittedBox(fit: BoxFit.scaleDown, child: BigNumber(value, unit)),
        Text(
          note,
          style: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
        ),
      ],
    ),
  );
}

class _FastCountdown extends StatelessWidget {
  final FastPhase phase;
  final DateTime now;

  const _FastCountdown({required this.phase, required this.now});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final left = phase.to.difference(now);
    return InkWell(
      onTap: () => open(context, const FastingScreen()),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Rounded up, so it never says 0 min before the time.
                  l.duration(Duration(minutes: (left.inSeconds / 60).ceil())),
                  style: const TextStyle(
                    fontSize: 32,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabularFigures,
                  ),
                ),
                Text(
                  phase.fasting ? l.untilIftar : l.untilSuhoorEnds,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            clockTime(phase.to),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              fontFeatures: tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
