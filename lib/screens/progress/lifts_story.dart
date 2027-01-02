import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/workout_provider.dart';
import '../../services/plus_service.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_scene.dart';
import '../plus/plus_lock.dart';
import '../workout/exercise_screen.dart';
import '../workout/live_screen.dart';
import '../workout/workout_bits.dart';
import 'progress_screen.dart';

/// The last workouts with one exercise as columns, and him behind them with
/// that weight on his shoulders.
class LiftsStory extends StatefulWidget {
  const LiftsStory({super.key});

  @override
  State<LiftsStory> createState() => _LiftsStoryState();
}

class _LiftsStoryState extends State<LiftsStory> {
  final _pet = Pet(x: 0, y: 0, shadow: false, instead: null);

  /// Null until another exercise is picked.
  String? _picked;

  /// The column that was touched. Null is the last one, and the whole story.
  int? _at;

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  /// The one that grew most, or else the one done last.
  String? _best(WorkoutProvider provider) {
    final all = provider.recentExercises;
    double growth(String exercise) {
      final history = provider.history(
        exercise,
        recent: PlusService.instance.locked,
      );
      return history.length < 2 ? 0 : history.last.$2 / history.first.$2;
    }

    return all.isEmpty
        ? null
        : all.reduce((a, b) => growth(b) > growth(a) ? b : a);
  }

  String _words(
    AppLocalizations l,
    WorkoutProvider provider,
    String exercise,
    double value,
  ) => (provider.bestOf(exercise)?.weight ?? 0) > 0
      ? '${kilos(value)} ${l.kg}'
      : setWords(l, exercise, 0, value.round());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final exercise = _picked ?? _best(provider);
    final history = exercise == null
        ? const <(DateTime, double)>[]
        : provider.history(
            exercise,
            recent: context.watch<PlusService>().locked,
          );
    if (exercise == null || history.isEmpty) return _empty(l);

    String say(double value) => _words(l, provider, exercise, value);
    final name = nameOf(l, exercise);
    final (first, last) = (history.first.$2, history.last.$2);
    final at = (_at ?? history.length - 1).clamp(0, history.length - 1);
    final whole = _at == null && history.length > 1;
    final weighted = (provider.bestOf(exercise)?.weight ?? 0) > 0;
    _pet.keep(weighted ? Habitually.lift : Habitually.sit);
    if (weighted) _pet.load(platesFor(history[at].$2, bars.first));
    return Story(
      World.move,
      title: whole && last > first
          ? l.liftUp(name, say(last - first))
          : l.liftAt(name, say(history[at].$2)),
      note: !whole
          ? l.longDate(history[at].$1)
          : last == first
          ? l.liftSame(history.length)
          : l.liftFromTo(say(first), say(last), history.length),
      bleeds: true,
      buttons: [
        (l.allMyLifts, () => _choose(l, provider)),
        (
          l.allTime,
          () {
            if (!needsPlus(context)) open(context, ExerciseScreen(exercise));
          },
        ),
      ],
      drawing: (low) => _columns(l, history, at, low, say, weighted),
    );
  }

  Widget _columns(
    AppLocalizations l,
    List<(DateTime, double)> history,
    int at,
    double low,
    String Function(double) say,
    bool weighted,
  ) {
    const world = World.move;
    return LayoutBuilder(
      builder: (context, box) {
        final highest = history.map((h) => h.$2).reduce(max);
        final full = low + (box.maxHeight - low) * 0.4;
        double height(int i) => max(low + 30, history[i].$2 / highest * full);
        final width = box.maxWidth / history.length;
        final x = box.maxWidth * 0.44;
        final ground =
            box.maxHeight -
            height((x / width).floor().clamp(0, history.length - 1));
        _pet
          ..x = x
          ..y = ground + 46
          ..scale = min(1, (ground + 46) / 290);
        final still = MediaQuery.disableAnimationsOf(context);
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                excludeFromSemantics: true,
                onTap: () => _pet.act(PetAct.lift),
                child: PetView(_pet),
              ),
            ),
            Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, (date, value)) in history.indexed) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey((_picked, i)),
                        tween: Tween(begin: still ? 1 : 0.6, end: 1),
                        duration: Duration(milliseconds: 360 + i * 40),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, child) =>
                            SizedBox(height: height(i) * t, child: child),
                        child: Pressable(
                          label: '${say(value)}, ${l.longDate(date)}',
                          selected: i == at,
                          scale: 1,
                          radius: 4,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _at = i);
                            _pet.act(PetAct.lift);
                          },
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(3, 8, 3, 0),
                            alignment: Alignment.topCenter,
                            color: i == at
                                ? world.ink
                                : Color.lerp(world.ink, world.deeper, 0.55),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                weighted ? kilos(value) : formatNumber(value),
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: i == at ? Colors.white : world.light,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _empty(AppLocalizations l) => Story(
    World.move,
    title: l.noLifts,
    note: l.noLiftsNote,
    buttons: [(l.startEmpty, () => openWorkout(context))],
    drawing: (_) => const HabitScene(null),
  );

  Future<void> _choose(AppLocalizations l, WorkoutProvider provider) async {
    final exercise = await showSheet<String>(
      context,
      Builder(
        builder: (sheet) => Material(
          type: MaterialType.transparency,
          child: InWorld(
            World.move,
            paint: false,
            child: Column(
              children: [
                for (final key in provider.recentExercises)
                  if (provider.history(key) case final h when h.isNotEmpty)
                    ExerciseRow(
                      key,
                      note: l.valueOn(
                        _words(l, provider, key, h.last.$2),
                        l.shortMonthDay(h.last.$1),
                      ),
                      onTap: () => Navigator.pop(sheet, key),
                    ),
              ],
            ),
          ),
        ),
      ),
      title: l.allMyLifts,
      world: World.move,
    );
    if (exercise == null || !mounted) return;
    setState(() {
      _picked = exercise;
      _at = null;
    });
  }
}
