import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/refit_ai.dart';
import '../../utils/dates.dart';
import '../../utils/food_art.dart';
import '../../utils/habit_icons.dart';
import '../../utils/number_input.dart';
import '../../utils/undo.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../water_tracker/water_tracking_screen.dart';
import '../workout/workout_bits.dart';

/// One thing that was logged from a sentence, as it is shown.
class Landed {
  final Said said;
  final World world;
  final String art, big, name;

  /// What he does with it. Null for prayer, which he stays away from.
  final PetAct? act;

  /// Null when it was there already.
  final Undo? undo;

  const Landed(
    this.said, {
    required this.world,
    required this.art,
    required this.big,
    required this.name,
    this.act,
    this.undo,
  });
}

/// Logs what was said, for today. Holds on to the providers, so that closing
/// the screen does not leave half of it out.
class Landing {
  Landing(BuildContext context)
    : l = AppLocalizations.of(context),
      _water = context.read(),
      _food = context.read(),
      _habits = context.read(),
      _fitness = context.read(),
      _workouts = context.read();

  final AppLocalizations l;
  final WaterProvider _water;
  final FoodProvider _food;
  final HabitProvider _habits;
  final FitnessProvider _fitness;
  final WorkoutProvider _workouts;

  /// Null when there is nothing in the app that fits it.
  Future<Landed?> log(Said said) async {
    final today = addDays(DateTime.now(), 0);
    // While fasting, the day of habits, mood and sleep lasts until dawn.
    final day = _habits.today;
    switch (said.kind) {
      case SaidKind.water:
        final ml = said.amount.round();
        final entry = await _water.addWater(ml);
        return Landed(
          said,
          world: World.water,
          art: vesselFor(ml),
          big: '${formatNumber(ml)} ${l.ml}',
          name: l.ofWater,
          act: PetAct.drink,
          undo: () => _water.removeEntry(entry.id),
        );
      case SaidKind.food:
        final entry = await _food.add(
          Food(
            name: said.which,
            calories: said.amount,
            protein: said.protein,
            carbs: said.carbs,
            fat: said.fat,
          ),
          meal: _food.suggestedMeal,
        );
        return Landed(
          said,
          world: World.food,
          art: foodArt(said.which),
          big: '${formatNumber(said.amount)} ${l.kcal}',
          name: said.which,
          act: PetAct.eat,
          undo: () => _food.remove(entry),
        );
      case SaidKind.habit:
        final habit = _habits.habits
            .where((h) => h.name == said.which)
            .firstOrNull;
        return habit == null ? null : _habit(said, habit, day);
      case SaidKind.set:
        return _set(said, today);
      case SaidKind.weight:
        return Landed(
          said,
          world: World.calm,
          art: 'scales',
          big: '${weightOf(said.amount)} ${l.kg}',
          name: l.weight,
          act: PetAct.nod,
          undo: await _fitness.logWeight(today, said.amount),
        );
      case SaidKind.steps:
        return Landed(
          said,
          world: World.move,
          art: 'shoes',
          big: formatNumber(said.amount),
          name: l.steps,
          act: PetAct.hop,
          undo: await _fitness.logSteps(today, said.amount.round()),
        );
      case SaidKind.sleep:
        final minutes = (said.amount * 60).round();
        // Only the length was said, so the time of waking up stays.
        final wake = _habits.getDailyLogForDate(day)?.wake ?? 7 * 60;
        return Landed(
          said,
          world: World.calm,
          art: 'bed',
          big: l.duration(Duration(minutes: minutes)),
          name: l.sleep,
          act: PetAct.yawn,
          undo: await _habits.saveDailyLog(
            date: day,
            night: (wake - minutes, wake),
          ),
        );
      case SaidKind.mood:
        final mood = said.amount.round();
        return Landed(
          said,
          world: World.wine,
          art: mood > 3 ? 'sun' : 'moon',
          big: l.moodLabels[mood],
          name: l.moodToday,
          act: PetAct.nod,
          undo: await _habits.saveDailyLog(date: day, mood: mood),
        );
    }
  }

  Future<Landed> _habit(Said said, Habit habit, DateTime day) async {
    final was = _habits.progressOn(habit, day);
    final now = (said.amount < 1 || habit.target == 1)
        ? habit.target
        : (was + said.amount.round()).clamp(0, habit.target);
    final there = was >= habit.target;
    if (!there) await _habits.setAmount(habit, day, now);
    final art = habitArt(habit.icon, habit.name);
    return Landed(
      said,
      world: habitWorld(habit),
      art: art,
      big: habit.name,
      name: there
          ? l.doneAlready
          : now < habit.target
          ? l.amountOf(now, habit.target, habit.unit)
          : l.done,
      act: isPrayer(habit.icon, habit.name)
          ? null
          : there
          ? PetAct.nod
          : art == 'dumbbell'
          ? PetAct.gym
          : PetAct.cheer,
      undo: there ? null : () => _habits.setAmount(habit, day, was),
    );
  }

  /// Goes to the workout that is open or was done today. Without one, the set
  /// gets a workout that is over as soon as it is written down.
  Future<Landed> _set(Said said, DateTime today) async {
    final open = _workouts.active ?? _workouts.finishedOn(today);
    final workout = open ?? await _workouts.start();
    final sets = [
      for (var i = 0; i < said.sets; i++)
        await _workouts.addSet(
          workout,
          exercise: said.which,
          weight: said.amount,
          reps: said.reps,
        ),
    ];
    if (open == null) await _workouts.finish(workout);
    final reps = formatNumber(said.reps);
    return Landed(
      said,
      world: World.move,
      art: said.amount > 0 ? 'plates' : 'dumbbell',
      big: said.amount > 0
          ? '\u2066${formatNumber(said.amount, decimals: 2)} × $reps\u2069'
          : '\u2066× $reps\u2069',
      name: said.sets > 1
          ? l.listed([nameOf(l, said.which), l.setCount(said.sets)])
          : nameOf(l, said.which),
      act: PetAct.gym,
      undo: () async {
        for (final set in sets) {
          await _workouts.removeSet(set.id);
        }
        if (open == null && _workouts.setsOf(workout.id).isEmpty) {
          await _workouts.delete(workout.id);
        }
      },
    );
  }
}
