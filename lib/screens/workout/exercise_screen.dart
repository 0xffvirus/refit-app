import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../figure/figure.dart';
import '../../figure/lifts.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../providers/workout_provider.dart';
import '../../services/plus_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import 'live_screen.dart';
import 'workout_bits.dart';

/// How one exercise is done, moved with a finger, and how it has gone.
class ExerciseScreen extends StatefulWidget {
  final String exercise;

  /// Opened from a workout that is already on it.
  final bool onlyLook;

  const ExerciseScreen(this.exercise, {super.key, this.onlyLook = false});

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  late final _player = switch (lifts[widget.exercise]) {
    final lift? => LiftPlayer(lift),
    null => null,
  };

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _add(WorkoutProvider provider) async {
    final l = AppLocalizations.of(context);
    final workout = provider.active!;
    final items = provider.itemsOf(workout);
    await provider.setItems(workout, [...items, PlanItem.of(widget.exercise)]);
    if (!mounted) return;
    showMessage(
      context,
      l.addedIt,
      onUndo: () => provider.setItems(workout, items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final key = widget.exercise;
    final going = provider.active;
    final there =
        going == null || provider.itemsOf(going).any((i) => i.exercise == key);
    final levels = musclesOf(key);
    final main = mainMuscles(key), helps = helpingMuscles(key);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.move.field,
        bottomNavigationBar: widget.onlyLook
            ? null
            : Foot(World.move, [
                Expanded(
                  child: BigButton(
                    there ? l.doItNow : l.addToWorkout,
                    onPressed: there
                        ? () => openWorkout(
                            context,
                            items: [PlanItem.of(key)],
                            exercise: key,
                          )
                        : () => _add(provider),
                  ),
                ),
              ]),
        body: InWorld(
          World.move,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      TopIcon(
                        'back',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 4),
                      TopTitle(nameOf(l, key)),
                      const SizedBox(width: 12),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      24 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    children: [
                      if (_player case final player?) Moving(player, key),
                      ..._best(l, provider),
                      if (main.isNotEmpty) ...[
                        _label(l.works),
                        Text(
                          l.muscles(main),
                          style: const TextStyle(
                            fontSize: 27,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (helps.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              l.helpedBy(l.muscles(helps, inside: true)),
                              style: const TextStyle(fontSize: 19, height: 1.3),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Center(child: BodyMap(levels, height: 290)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 6),
    child: Semantics(
      header: true,
      child: Text(text, style: const TextStyle(fontSize: 18, height: 1.3)),
    ),
  );

  List<Widget> _best(AppLocalizations l, WorkoutProvider provider) {
    final best = provider.bestOf(widget.exercise);
    if (best == null) return const [];
    final load = exerciseOf(widget.exercise).load;
    final locked = context.watch<PlusService>().locked;
    final all = provider.history(widget.exercise, count: 1000);
    final history = locked
        ? provider.history(widget.exercise, recent: true)
        : all;
    final most = history.fold(0.0, (most, h) => max(most, h.$2));
    final low = history.fold(most, (low, h) => min(low, h.$2));
    String say(double value) => best.weight > 0
        ? kilos(value)
        : load.timed
        ? clock(value.round())
        : formatNumber(value);
    Widget fact(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 18, height: 1.2)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 42,
                height: 1.1,
                fontWeight: FontWeight.w800,
                fontFeatures: tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
    return [
      const SizedBox(height: 24),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          fact(l.yourBest, wordsOf(l, best)),
          if (best.weight > 0 && best.reps > 1) ...[
            const SizedBox(width: 16),
            fact(
              l.oneRepAbout,
              '${massShown(oneRepMax(best)).round()} ${l.kg}',
            ),
          ],
        ],
      ),
      if (history.length > 1) ...[
        _label(
          best.weight > 0
              ? l.heaviestSets
              : load == Load.time
              ? l.longestHolds
              : load == Load.minutes
              ? l.longestTimes
              : l.mostReps,
        ),
        SizedBox(
          height: 176,
          // The newest are in sight, and the rest a push away.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: SizedBox(
                width: max(box.maxWidth, history.length * 44),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, (date, value)) in history.indexed) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        child: Semantics(
                          label: '${l.shortDate(date)}, ${say(value)}',
                          excludeSemantics: true,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  say(value),
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: value == most
                                        ? FontWeight.w800
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                // The lowest still stands for something.
                                height: most == low
                                    ? 110
                                    : 46 + 84 * (value - low) / (most - low),
                                decoration: BoxDecoration(
                                  color: value == most
                                      ? World.move.ink
                                      : World.move.deep,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
      if (locked && all.length > history.length)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: PlusRow(
            l.olderLifts,
            l.timesMore(all.length - history.length),
          ),
        ),
    ];
  }
}

/// The figure, the words for where it is, and the track a finger moves it on.
class Moving extends StatelessWidget {
  final LiftPlayer player;
  final String exercise;

  /// A lower figure, without the buttons.
  final bool short;

  const Moving(this.player, this.exercise, {super.key, this.short = false});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = World.of(context);
    final cues = exerciseOf(exercise).cues;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, box) {
        const knob = 60.0;
        final way = box.maxWidth - knob;
        void drag(DragUpdateDetails d) =>
            player.at = player.at + d.delta.dx * (rtl ? -1 : 1) / way;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: () => player.playing = !player.playing,
              onHorizontalDragUpdate: drag,
              excludeFromSemantics: true,
              child: SizedBox(
                height: short ? 264 : 320,
                child: LiftView(player),
              ),
            ),
            if (cues.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: ListenableBuilder(
                  listenable: player,
                  builder: (context, _) {
                    final (ar, en) = cues[player.lift.cueAt(player.at)];
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        l.isArabic ? ar : en,
                        style: const TextStyle(
                          fontSize: 25,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 10),
            ListenableBuilder(
              listenable: player,
              builder: (context, _) => Semantics(
                slider: true,
                label: l.moveThrough,
                value: '${(player.at * 100).round()}%',
                increasedValue:
                    '${(min(0.999, player.at + 0.1) * 100).round()}%',
                decreasedValue: '${(max(0, player.at - 0.1) * 100).round()}%',
                onIncrease: () => player.at = player.at + 0.1,
                onDecrease: () => player.at = player.at - 0.1,
                child: GestureDetector(
                  excludeFromSemantics: true,
                  onTapDown: (d) {
                    final x = rtl
                        ? box.maxWidth - d.localPosition.dx
                        : d.localPosition.dx;
                    player.at = (x - knob / 2) / way;
                  },
                  onHorizontalDragUpdate: drag,
                  child: Container(
                    height: knob,
                    decoration: BoxDecoration(
                      color: world.deep,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        PositionedDirectional(
                          start: 0,
                          top: 0,
                          bottom: 0,
                          width: player.at * way + knob,
                          child: ColoredBox(color: world.light),
                        ),
                        PositionedDirectional(
                          start: player.at * way,
                          top: 0,
                          bottom: 0,
                          width: knob,
                          child: Container(
                            decoration: BoxDecoration(
                              color: world.ink,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < 2; i++)
                                  Container(
                                    width: 4,
                                    height: 20,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: world.field,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!short) ...[
              const SizedBox(height: 6),
              ListenableBuilder(
                listenable: player,
                builder: (context, _) => Row(
                  children: [
                    Expanded(
                      child: BigButton(
                        player.playing ? l.hold : l.play,
                        quiet: true,
                        small: true,
                        onPressed: () => player.playing = !player.playing,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Semantics(
                        toggled: player.speed < 1,
                        child: BigButton(
                          l.slow,
                          quiet: true,
                          small: true,
                          color: player.speed < 1 ? world.light : null,
                          onPressed: () => player
                            ..speed = player.speed < 1 ? 1 : 0.4
                            ..playing = true
                            ..step(0),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
