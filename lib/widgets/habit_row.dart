import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../art/drawing.dart';
import '../l10n/app_localizations.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../services/sounds.dart';
import '../utils/app_theme.dart';
import '../utils/habit_icons.dart';
import 'ui.dart';

/// A habit on one day. Tapping ticks it, or asks how much for habits with an
/// amount.
class HabitRow extends StatelessWidget {
  final Habit habit;
  final DateTime date;

  const HabitRow({super.key, required this.habit, required this.date});

  Future<void> _tap(BuildContext context, int amount) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<HabitProvider>();
    if (habit.target <= 1) {
      HapticFeedback.selectionClick();
      if (!isPrayer(habit.icon, habit.name)) {
        Sounds.play(amount > 0 ? Sound.undo : Sound.done);
      }
      return provider.toggleHabitForDate(habit.id, date);
    }
    final entered = await askNumber(
      context,
      title: habit.name,
      unit: l.unitWord(habit.target, habit.unit),
      initial: amount > 0 ? amount : null,
      whole: true,
      allowZero: true,
    );
    if (entered != null) {
      if (!isPrayer(habit.icon, habit.name) && entered > amount) {
        Sounds.play(entered < habit.target ? Sound.pop : Sound.done);
      }
      await provider.setAmount(habit, date, entered.toInt());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    final done = provider.isHabitCompletedOnDate(habit.id, date);
    final amount = provider.amountOn(habit.id, date);
    final streak = provider.streaks[habit.id] ?? 0;
    final counted = habit.target > 1;
    final detail = [
      if (counted) l.amountOf(amount, habit.target, habit.unit),
      if (habit.isWeekly)
        l.timesThisWeek(
          provider.timesInWeek(habit.id, date),
          habit.weeklyTarget,
        ),
      if (streak > 1)
        habit.isWeekly ? l.streakWeeks(streak) : l.streakDays(streak),
    ].join(' · ');

    return MergeSemantics(
      child: Semantics(
        checked: done,
        child: ItemRow(
          art: habitArt(habit.icon, habit.name),
          title: habit.name,
          subtitle: detail.isEmpty ? null : detail,
          onTap: () => _tap(context, amount),
          trailing: _Tick(
            done: done,
            progress: counted ? amount / habit.target : 0,
          ),
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  final bool done;
  final double progress;

  const _Tick({required this.done, required this.progress});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 36,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CircularProgressIndicator(
          value: progress.clamp(0, 1),
          strokeWidth: 4,
          color: AppColors.accent,
          backgroundColor: AppColors.borderLight,
        ),
        AnimatedScale(
          scale: done ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: AppIcon('check', size: 22, color: AppColors.background),
            ),
          ),
        ),
      ],
    ),
  );
}
