import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../art/mood_faces.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/fasting_service.dart';
import '../../services/parts.dart';
import '../../services/sounds.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/habit_row.dart';
import '../../widgets/ui.dart';
import '../fasting/fasting_screen.dart';
import '../food/add_food_screen.dart';
import '../food/food_diary_screen.dart';
import '../workout/live_screen.dart';
import '../habit_tracker/habit_editor_screen.dart';
import '../habit_tracker/habit_grid_screen.dart';
import '../habit_tracker/mood_sleep_screen.dart';
import '../progress/steps_story.dart';
import '../progress/weight_sheet.dart';
import '../settings/settings_screen.dart';
import '../water_tracker/water_tracking_screen.dart';

/// The whole day as a list, where anything can be logged or changed.
Future<void> showDaySheet(
  BuildContext context, {
  DateTime Function() clock = DateTime.now,
}) => showSheet<void>(context, _DaySheet(clock: clock));

class _DaySheet extends StatelessWidget {
  final DateTime Function() clock;

  const _DaySheet({required this.clock});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final food = context.watch<FoodProvider>();
    final habits = context.watch<HabitProvider>();
    final fitness = context.watch<FitnessProvider>();
    final workouts = context.watch<WorkoutProvider>();
    final fasting = context.watch<FastingService>();
    final shows = context.watch<Parts>().shows;
    final now = clock();
    final today = habits.today;
    final phase = fasting.phaseAt(now);
    final due = habits.habitsFor(today);
    final target = fitness.macroTargets['calories'] ?? 0;
    final weight = fitness.latestWeight;
    final log = habits.getDailyLogForDate(today);
    // Weight and steps come from the calendar day, like Apple Health's.
    final date = addDays(now, 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                header: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l.soFar(l.weekdays[today.weekday % 7]),
                    style: const TextStyle(
                      fontSize: 32,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l.settings,
              icon: const AppIcon('settings', size: 26),
              onPressed: () => open(context, const SettingsScreen()),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (const [AppPart.water, AppPart.food, AppPart.habits].any(shows)) ...[
          _Slats(today: today),
          const SizedBox(height: 16),
        ],
        if (phase != null || shows(AppPart.water))
          Panel.rows(
            children: [
              if (phase != null)
                ItemRow(
                  art: 'lantern',
                  title: l.duration(
                    Duration(
                      // Rounded up, so it never says 0 min before the time.
                      minutes: (phase.to.difference(now).inSeconds / 60).ceil(),
                    ),
                  ),
                  subtitle: phase.fasting ? l.untilIftar : l.untilSuhoorEnds,
                  value: clockTime(phase.to),
                  onTap: () => open(context, const FastingScreen()),
                ),
              if (shows(AppPart.water))
                ItemRow(
                  art: 'glass',
                  title: '${formatNumber(water.totalMl)} ${l.ml}',
                  subtitle: l.ofMl(formatNumber(water.dailyGoalMl)),
                  trailing: _Small(
                    signed(200),
                    label: l.addMl(200),
                    onTap: () {
                      Sounds.play(Sound.water);
                      water.addWater(200);
                    },
                  ),
                  onTap: () => open(context, const WaterTrackingScreen()),
                ),
            ],
          ),
        if (shows(AppPart.habits)) ...[
          SectionLabel(
            due.isEmpty
                ? l.habits
                : '${l.habits} · ${l.doneOf(habits.completedCountForDate(today), due.length)}',
            trailing: _Small(
              l.allHabits,
              onTap: () => open(context, const HabitGridScreen()),
            ),
          ),
          Panel.rows(
            children: [
              for (final habit in due)
                HabitRow(key: ValueKey(habit.id), habit: habit, date: today),
              if (due.isEmpty && habits.habits.isNotEmpty)
                ItemRow(art: 'plant', title: l.nothingDueToday),
              ItemRow(
                icon: Icons.add,
                title: l.newHabit,
                onTap: () => open(context, const HabitEditorScreen()),
              ),
            ],
          ),
        ],
        if (shows(AppPart.food)) ...[
          SectionLabel(
            '${l.food} · ${formatNumber(food.total.calories)} '
            '${target > 0 ? l.ofKcal(formatNumber(target)) : l.kcal}',
            trailing: _Small(
              l.foodDiary,
              onTap: () => open(context, const FoodDiaryScreen()),
            ),
          ),
          Panel.rows(
            children: [
              for (final e in food.entries)
                ItemRow(
                  art: foodArt(e.name),
                  title: e.name.isEmpty ? l.earlierTotal : e.name,
                  subtitle: '${l.mealName(e.meal)} · ${clockTime(e.createdAt)}',
                  value: '${formatNumber(e.calories)} ${l.kcal}',
                ),
              ItemRow(
                icon: Icons.add,
                title: l.addFood,
                onTap: () => open(context, const AddFoodScreen()),
              ),
            ],
          ),
        ],
        if (const [
          AppPart.workout,
          AppPart.body,
          AppPart.sleep,
        ].any(shows)) ...[
          SectionLabel(l.log),
          Panel.rows(
            children: [
              if (shows(AppPart.workout))
                ItemRow(
                  art: 'dumbbell',
                  title: l.workout,
                  subtitle: workouts.active == null
                      ? null
                      : l.setCount(workouts.setsOf(workouts.active!.id).length),
                  trailing: Text(
                    workouts.active == null ? l.start : l.resume,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () => openWorkout(context),
                ),
              if (shows(AppPart.body)) ...[
                ItemRow(
                  art: 'scales',
                  title: l.weight,
                  subtitle: weight == null || isSameDay(weight.date, date)
                      ? null
                      : l.asOf(l.longDate(weight.date)),
                  value: weight == null
                      ? null
                      : '${weightOf(weight.weight)} ${l.kg}',
                  onTap: () => logWeight(context),
                ),
                ItemRow(
                  art: 'shoes',
                  title: l.steps,
                  subtitle: l.ofTarget(formatNumber(fitness.stepGoal)),
                  value: formatNumber(fitness.todaySteps),
                  onTap: () => enterSteps(context, date, fitness.todaySteps),
                ),
              ],
              if (shows(AppPart.sleep)) ...[
                ItemRow(
                  art: 'bed',
                  title: l.sleep,
                  value: log == null || log.sleepHours == 0
                      ? null
                      : l.duration(
                          Duration(minutes: (log.sleepHours * 60).round()),
                        ),
                  onTap: () =>
                      open(context, MoodSleepScreen(selectedDate: today)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.mood,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      MoodPicker(
                        value: log?.mood ?? 0,
                        onChanged: (mood) => logMood(context, today, mood),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// A small button inside a row or beside a label.
class _Small extends StatelessWidget {
  final String text;
  final String? label;
  final VoidCallback onTap;

  const _Small(this.text, {this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    radius: 18,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 19,
            height: 1.25,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

/// The day as one bar. Water, food and habits each fill an equal part of it, a
/// piece for everything logged, in the order it came.
class _Slats extends StatelessWidget {
  final DateTime today;

  const _Slats({required this.today});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final food = context.watch<FoodProvider>();
    final habits = context.watch<HabitProvider>();
    final target =
        context.watch<FitnessProvider>().macroTargets['calories'] ?? 0;
    final shows = context.watch<Parts>().shows;
    final shown = [
      AppPart.water,
      AppPart.food,
      AppPart.habits,
    ].where(shows).length;
    final done = shows(AppPart.habits)
        ? habits.completedCountForDate(today)
        : 0;
    final due = max(habits.habitsFor(today).length, done);
    final goal = max(water.dailyGoalMl, water.totalMl);
    final calories = max(target > 0 ? target : 2000, food.total.calories);
    final slats = <(DateTime, Color, double)>[
      if (shows(AppPart.water))
        for (final e in water.entries)
          (e.createdAt, World.water.field, e.amountMl / goal),
      if (shows(AppPart.food))
        for (final e in food.entries)
          (e.createdAt, World.food.field, e.calories / calories),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return Semantics(
      label: l.soFar(l.today),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: AppColors.surface,
          child: SizedBox(
            height: 46,
            child: LayoutBuilder(
              builder: (context, box) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (color, part) in [
                    for (final (_, color, part) in slats) (color, part),
                    // Habits don't keep their hour, so they come last.
                    for (var h = 0; h < done; h++) (World.done.field, 1 / due),
                  ])
                    Container(
                      width: box.maxWidth / shown * part,
                      decoration: BoxDecoration(
                        color: color,
                        border: const BorderDirectional(
                          end: BorderSide(color: AppColors.surface, width: 3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
