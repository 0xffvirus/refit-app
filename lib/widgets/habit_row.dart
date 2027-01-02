import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../utils/app_theme.dart';
import '../utils/habit_icons.dart';
import 'ui.dart';

/// A habit on one day. Tapping ticks it, or asks how much for habits with an
/// amount.
class HabitRow extends StatelessWidget {
  final Habit habit;
  final DateTime date;
  final VoidCallback? onEdit;

  const HabitRow({
    super.key,
    required this.habit,
    required this.date,
    this.onEdit,
  });

  Future<void> _tap(BuildContext context, int amount) async {
    final provider = context.read<HabitProvider>();
    if (habit.target <= 1) {
      HapticFeedback.selectionClick();
      return provider.toggleHabitForDate(habit.id, date);
    }
    final entered = await askNumber(
      context,
      title: habit.name,
      unit: habit.unit,
      initial: amount > 0 ? amount : null,
      whole: true,
      allowZero: true,
    );
    if (entered != null) {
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
      if (counted) '${l.doneOf(amount, habit.target)} ${habit.unit}'.trim(),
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
          icon: habitIcon(habit.icon),
          iconColor: habitColor(habit.color),
          title: habit.name,
          subtitle: detail.isEmpty ? null : detail,
          onTap: () => _tap(context, amount),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onEdit != null)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.textTertiary,
                  tooltip: l.edit,
                  onPressed: onEdit,
                ),
              _Tick(done: done, progress: counted ? amount / habit.target : 0),
            ],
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
    dimension: 28,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CircularProgressIndicator(
          value: progress.clamp(0, 1),
          strokeWidth: 2,
          backgroundColor: AppColors.borderLight,
        ),
        AnimatedScale(
          scale: done ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check, size: 18, color: AppColors.background),
          ),
        ),
      ],
    ),
  );
}

/// Ready-made habits to start from.
class HabitIdeas extends StatelessWidget {
  final VoidCallback onOwn;

  const HabitIdeas({super.key, required this.onOwn});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const plus = Icon(Icons.add, size: 20, color: AppColors.textSecondary);
    return Panel.rows(
      children: [
        for (final (icon, name) in l.habitIdeas)
          ItemRow(
            icon: habitIcon(icon),
            title: name,
            trailing: plus,
            onTap: () =>
                context.read<HabitProvider>().addHabit(name, icon: icon),
          ),
        ItemRow(icon: Icons.edit_outlined, title: l.ownHabit, onTap: onOwn),
      ],
    );
  }
}
