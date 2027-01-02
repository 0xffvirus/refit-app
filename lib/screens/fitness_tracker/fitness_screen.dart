import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/tutorial_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../widgets/tutorial/tutorial_steps.dart';
import '../../widgets/ui.dart';
import '../food/food_diary_screen.dart';
import 'week_detail_screen.dart';
import 'week_list_screen.dart';
import 'workout_screen.dart';

class FitnessScreen extends StatefulWidget {
  const FitnessScreen({super.key});

  @override
  State<FitnessScreen> createState() => _FitnessScreenState();
}

class _FitnessScreenState extends State<FitnessScreen> {
  final _weekKey = GlobalKey();
  bool _allWorkouts = false;

  @override
  void initState() {
    super.initState();
    TutorialService.instance.pendingTab.addListener(_onPendingTab);
  }

  @override
  void dispose() {
    TutorialService.instance.pendingTab.removeListener(_onPendingTab);
    super.dispose();
  }

  void _onPendingTab() {
    if (TutorialService.instance.pendingTab.value != TabId.fitness) return;
    TutorialService.instance.clearPending(TabId.fitness);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _weekKey.currentContext == null) return;
      showCoachMarks(
        context: context,
        targets: fitnessTargets(context: context, weekKey: _weekKey),
        onSeen: () => TutorialService.instance.markSeen(TabId.fitness),
      );
    });
  }

  Future<void> _start() async {
    final workout = await context.read<WorkoutProvider>().start();
    if (mounted) open(context, WorkoutScreen(workoutId: workout.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fitness = context.watch<FitnessProvider>();
    final provider = context.watch<WorkoutProvider>();
    final sunday = sundayOf(DateTime.now());
    final week = fitness.weeks
        .where((w) => isSameDay(w.startDate, sunday))
        .firstOrNull;
    final done = [
      for (final w in provider.workouts)
        if (w.finishedAt != null) w,
    ];
    final records = provider.records;

    return Scaffold(
      appBar: AppBar(title: Text(l.fitness)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          FilledButton(
            onPressed: _start,
            child: Text(
              provider.active == null ? l.startWorkout : l.resumeWorkout,
            ),
          ),
          const SizedBox(height: 16),
          Panel.rows(
            children: [
              if (week != null)
                ItemRow(
                  key: _weekKey,
                  icon: Icons.calendar_view_week_outlined,
                  title: l.thisWeek,
                  subtitle: l.weekContents,
                  onTap: () => open(context, WeekDetailScreen(week: week)),
                ),
              ItemRow(
                icon: Icons.restaurant_outlined,
                title: l.foodDiary,
                onTap: () => open(context, const FoodDiaryScreen()),
              ),
              ItemRow(
                icon: Icons.history,
                title: l.weeklyRecords,
                onTap: () => open(context, const WeekListScreen()),
              ),
            ],
          ),
          SectionLabel(l.workouts),
          if (done.isEmpty)
            Panel(
              child: Text(
                l.noWorkouts,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            Panel.rows(
              children: [
                for (final w in _allWorkouts ? done : done.take(5))
                  ItemRow(
                    title: l.shortDate(w.date),
                    subtitle: {
                      for (final s in provider.setsOf(w.id))
                        exerciseName(s.exercise, arabic: l.isArabic),
                    }.join(l.isArabic ? '، ' : ', '),
                    trailing: Text(
                      l.setCount(provider.setsOf(w.id).length),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    onTap: () => open(context, WorkoutScreen(workoutId: w.id)),
                  ),
                if (!_allWorkouts && done.length > 5)
                  ItemRow(
                    title: l.showAll(done.length),
                    trailing: const Icon(
                      Icons.expand_more,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                    onTap: () => setState(() => _allWorkouts = true),
                  ),
              ],
            ),
          if (records.isNotEmpty) ...[
            SectionLabel(l.records),
            Panel.rows(
              children: [
                for (final set in records.take(8))
                  ItemRow(
                    title: exerciseName(set.exercise, arabic: l.isArabic),
                    subtitle: l.oneRepEstimate(formatNumber(oneRepMax(set))),
                    value: setLabel(l, set),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
