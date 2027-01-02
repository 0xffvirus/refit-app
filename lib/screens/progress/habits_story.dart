import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/habit_provider.dart';
import '../../utils/dates.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_grid_screen.dart';
import 'progress_screen.dart';
import 'week_columns.dart';
import 'week_screen.dart';

/// How much of each day of this week was done. He sits on the one you look at.
class HabitsStory extends StatefulWidget {
  const HabitsStory({super.key});

  @override
  State<HabitsStory> createState() => _HabitsStoryState();
}

class _HabitsStoryState extends State<HabitsStory> {
  /// Above the columns, for him.
  static const _seat = 104.0;

  final _pet = Pet(x: 0, y: 0, scale: 0.44, shadow: false, instead: null)
    ..be(Habitually.sit);
  int? _at;

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final habits = context.watch<HabitProvider>();
    final today = habits.today;
    final sunday = sundayOf(today);
    final at = _at ?? today.weekday % 7;
    final shares = [
      for (var i = 0; i < 7; i++) habits.shareOf(addDays(sunday, i)),
    ];
    String say(int i) {
      final date = addDays(sunday, i);
      final day = l.onDay(date, today: isSameDay(date, today));
      final all = habits.habitsFor(date).length;
      final done = habits.completedCountForDate(date);
      return all == 0
          ? l.nothingPlanned(day)
          : done >= all
          ? l.everyHabit(day)
          : l.someHabits(done, all, day);
    }

    return Story(
      World.done,
      title: l.fullDays(shares.where((s) => s != null && s >= 1).length),
      note: say(at),
      words: 0.34,
      buttons: [
        (l.habits, () => open(context, const HabitGridScreen(month: true))),
        (l.yourWeek, () => open(context, const WeekScreen())),
      ],
      drawing: (_) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(
          builder: (context, box) {
            final seat = box.maxHeight < 200 ? box.maxHeight * 0.4 : _seat;
            final room = box.maxHeight - seat - WeekColumns.names;
            _pet
              ..x = box.maxWidth * (at + 0.5) / 7
              ..y =
                  box.maxHeight -
                  WeekColumns.names -
                  WeekColumns.heightOf(shares[at], 1, room) +
                  2
              ..scale = 0.44 * seat / _seat;
            return Stack(
              children: [
                Padding(
                  padding: EdgeInsets.only(top: seat),
                  child: WeekColumns(
                    sunday: sunday,
                    values: shares,
                    max: 1,
                    full: (v) => v >= 1,
                    selected: at,
                    onSelect: (i) {
                      setState(() => _at = i);
                      _pet.act(PetAct.hop);
                    },
                    say: say,
                  ),
                ),
                Positioned.fill(child: IgnorePointer(child: PetView(_pet))),
              ],
            );
          },
        ),
      ),
    );
  }
}
