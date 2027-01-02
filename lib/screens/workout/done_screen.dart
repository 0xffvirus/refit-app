import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../art/drawing.dart';
import '../../figure/figure.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../models/workout.dart';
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
import '../recipes/recipe_bits.dart';
import 'sets_sheet.dart';
import 'workout_bits.dart';

/// Pink shows on lime, where the lit colour of other screens would not.
const _lit = Color(0xFFFF6FA3);

/// A workout that is over: right after it, or any time later.
class DoneScreen extends StatefulWidget {
  final String workoutId;
  final bool fresh;

  const DoneScreen(this.workoutId, {super.key, this.fresh = false});

  @override
  State<DoneScreen> createState() => _DoneScreenState();
}

class _DoneScreenState extends State<DoneScreen> {
  final _pet = Pet(x: 0, y: 0, scale: 0.5, instead: 'bed', insteadSize: 0.9);

  @override
  void initState() {
    super.initState();
    _rest();
  }

  Future<void> _rest() async {
    if (widget.fresh) {
      // A record in the last set has no screen of its own.
      final provider = context.read<WorkoutProvider>();
      final last = provider.setsOf(widget.workoutId).lastOrNull;
      if (last != null && provider.isRecord(last)) {
        await _pet.act(PetAct.surprise);
        if (!mounted) return;
      }
      await _pet.act(PetAct.proud);
      if (!mounted) return;
      await _pet.act(PetAct.yawn);
      if (!mounted) return;
    }
    _pet.be(Habitually.sleep, item: 'bed');
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  Future<void> _delete(WorkoutProvider provider, Workout workout) async {
    final l = AppLocalizations.of(context);
    final sets = provider.setsOf(workout.id);
    await provider.delete(workout.id);
    if (!mounted) return;
    showMessage(
      context,
      l.workoutDeleted,
      onUndo: () => provider.restore(workout, sets),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final workout = provider.workouts
        .where((w) => w.id == widget.workoutId)
        .firstOrNull;
    const world = World.done;
    if (workout == null) return ColoredBox(color: world.field);
    final sets = provider.setsOf(workout.id);
    final items = [
      for (final i in provider.itemsOf(workout))
        if (sets.any((s) => s.exercise == i.exercise)) i.exercise,
    ];
    // The best of today's records for each exercise.
    final records = {
      for (final s in sets)
        if (provider.isRecord(s)) s.exercise: s,
    };
    final volume = provider.volumeOf(workout.id);
    final camels = volume ~/ 500;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        bottomNavigationBar: Foot(world, [
          BigButton(
            l.share,
            quiet: true,
            onPressed: () =>
                showSheet<void>(context, _Share(workout), title: l.share),
          ),
          Expanded(
            child: BigButton(l.good, onPressed: () => Navigator.pop(context)),
          ),
        ]),
        body: InWorld(
          world,
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 20),
              children: [
                if (!widget.fresh)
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
                        TopTitle(l.longDate(workout.date)),
                        TopIcon(
                          'trash',
                          l.deleteWorkout,
                          () => _delete(provider, workout),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l.workoutDone(workout.day),
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.2),
                          style: askStyle(l, 62),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.listed([
                          l.minutes(provider.minutesOf(workout)),
                          l.setCount(sets.length),
                        ]),
                        style: const TextStyle(fontSize: 22),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _scene(l, items),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final set in records.values)
                        _record(l, provider, set),
                      if (volume > 0) ...[
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            '${formatNumber(massShown(volume))} ${l.kg}',
                            style: askStyle(l, 62).copyWith(height: 1.1),
                          ),
                        ),
                        Text(
                          camels == 0
                              ? l.movedInAll
                              : '${l.movedInAll} ${l.camels(camels)}.',
                          style: const TextStyle(fontSize: 21, height: 1.3),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (items.isNotEmpty)
                        Panel.rows(
                          children: [
                            for (final key in items)
                              ExerciseRow(
                                key,
                                note: l.listed([
                                  for (final s in sets)
                                    if (s.exercise == key) wordsOf(l, s),
                                ]),
                                trailing: const AppIcon('edit', size: 22),
                                onTap: () => showSets(context, workout.id, key),
                              ),
                          ],
                        ),
                      if (provider.workouts.first.id == workout.id)
                        ..._next(l, provider, workout, items),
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

  /// What to lift the next time, as long as this was the last.
  List<Widget> _next(
    AppLocalizations l,
    WorkoutProvider provider,
    Workout workout,
    List<String> done,
  ) {
    final to = [
      for (final item in provider.itemsOf(workout))
        if (done.contains(item.exercise))
          (
            item.exercise,
            nextLift(item, [
              for (final s in provider.setsOf(workout.id))
                if (s.exercise == item.exercise) s,
            ])!,
          ),
    ];
    if (to.isEmpty) return const [];
    return [
      const SizedBox(height: 16),
      if (context.watch<PlusService>().locked)
        PlusRow(l.nextTime, l.nextTimeNote, art: 'plates')
      else ...[
        SectionLabel(l.nextTime),
        Panel.rows(
          children: [
            for (final (key, next) in to)
              ExerciseRow(key, note: setWords(l, key, next.weight, next.reps)),
          ],
        ),
      ],
    ];
  }

  Widget _scene(AppLocalizations l, List<String> items) => SizedBox(
    height: 320,
    child: LayoutBuilder(
      builder: (context, box) {
        _pet
          ..x = box.maxWidth * 0.56
          ..y = box.maxHeight - 18;
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: HabitGround(World.done, 46, mirror: l.isArabic),
              ),
            ),
            BodyMap(levelsOf(items), height: 262, lit: _lit),
            Positioned.fill(child: IgnorePointer(child: PetView(_pet))),
          ],
        );
      },
    ),
  );

  Widget _record(AppLocalizations l, WorkoutProvider provider, WorkoutSet set) {
    // What stood before this workout, not the set before in it.
    final first = provider
        .setsOf(set.workoutId)
        .firstWhere((s) => s.exercise == set.exercise);
    final was =
        provider.bestOf(set.exercise, before: first) ??
        provider.bestOf(set.exercise, before: set);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: InWorld(
          World.move,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                ExercisePicture(set.exercise, size: 84),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.listed([l.newRecord, nameOf(l, set.exercise)]),
                        style: const TextStyle(fontSize: 18, height: 1.25),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          wordsOf(l, set),
                          softWrap: false,
                          style: const TextStyle(
                            fontSize: 42,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (was != null)
                        Text(
                          l.wasBefore(wordsOf(l, was)),
                          style: const TextStyle(fontSize: 18),
                        ),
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
}

/// A picture of the workout to send to someone.
class _Share extends StatefulWidget {
  final Workout workout;

  const _Share(this.workout);

  @override
  State<_Share> createState() => _ShareState();
}

class _ShareState extends State<_Share> {
  final _card = GlobalKey();
  bool _weight = true;

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    // An iPad shows the choices beside what was tapped.
    final box = context.findRenderObject()! as RenderBox;
    final from = box.localToGlobal(Offset.zero) & box.size;
    try {
      final card =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await card.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await Share.shareXFiles([
        XFile.fromData(
          bytes!.buffer.asUint8List(),
          mimeType: 'image/png',
          name: 'workout.png',
        ),
      ], sharePositionOrigin: from);
    } catch (e) {
      debugPrint('Share: $e');
      if (mounted) showMessage(context, l.shareFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    final workout = widget.workout;
    final sets = provider.setsOf(workout.id);
    final volume = provider.volumeOf(workout.id);
    final shown = _weight && volume > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _card,
          child: MediaQuery.withNoTextScaling(
            child: InWorld(
              World.done,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.workoutDone(workout.day), style: askStyle(l, 46)),
                    const SizedBox(height: 14),
                    Center(
                      child: BodyMap(
                        levelsOf({for (final s in sets) s.exercise}),
                        height: 210,
                        lit: _lit,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (final (value, unit) in [
                          if (shown) (formatNumber(massShown(volume)), l.kg),
                          ('${sets.length}', l.setsWord),
                          (
                            '${provider.minutesOf(workout)}',
                            l.minutesWord(provider.minutesOf(workout)),
                          ),
                        ])
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 16,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      value,
                                      style: const TextStyle(
                                        fontSize: 36,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      unit,
                                      style: const TextStyle(fontSize: 18),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (volume > 0)
          Panel.rows(
            children: [
              SwitchListTile(
                title: Text(
                  l.showWeight,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                value: _weight,
                onChanged: (on) => setState(() => _weight = on),
              ),
            ],
          ),
        const SizedBox(height: 10),
        BigButton(l.share, onPressed: _send),
      ],
    );
  }
}
