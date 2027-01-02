import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../figure/figure.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../providers/workout_provider.dart';
import '../../services/plus_service.dart';
import '../../utils/exercises.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import 'exercise_screen.dart';
import 'library_screen.dart';
import 'live_screen.dart';
import 'workout_bits.dart';

/// The exercises of one day of the program, to change and to start.
class DayScreen extends StatelessWidget {
  final DayKind day;

  const DayScreen(this.day, {super.key});

  /// Changes the day and offers the way back.
  void _save(BuildContext context, List<PlanItem> items, {String? saying}) {
    final provider = context.read<WorkoutProvider>();
    final before = provider.program!;
    provider.saveProgram(before.withList(day, items));
    if (saying != null) {
      showMessage(context, saying, onUndo: () => provider.saveProgram(before));
    }
  }

  Future<void> _add(BuildContext context, List<PlanItem> items) async {
    final l = AppLocalizations.of(context);
    final key = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const LibraryScreen(pick: true),
      ),
    );
    if (key == null || !context.mounted) return;
    if (items.any((i) => i.exercise == key)) {
      return showMessage(context, l.alreadyInDay);
    }
    _save(context, [
      ...items,
      PlanItem.of(key),
    ], saying: l.listed([l.addedIt, nameOf(l, key)]));
  }

  Future<void> _edit(
    BuildContext context,
    List<PlanItem> items,
    PlanItem item,
  ) async {
    // How it is done is there for everyone.
    if (PlusService.instance.locked) {
      return open(context, ExerciseScreen(item.exercise));
    }
    final l = AppLocalizations.of(context);
    final choice = await showSheet<Object>(
      context,
      _ItemSheet(day, item.exercise),
      title: nameOf(l, item.exercise),
    );
    if (choice == null || !context.mounted) return;
    // The sheet may have changed the numbers.
    final now = context.read<WorkoutProvider>().program!.listOf(day);
    switch (choice) {
      case _Ask.see:
        open(context, ExerciseScreen(item.exercise));
      case _Ask.remove:
        _save(context, [
          for (final i in now)
            if (i.exercise != item.exercise) i,
        ], saying: l.removed(nameOf(l, item.exercise)));
      case final String other:
        _save(context, [
          for (final i in now)
            i.exercise == item.exercise
                ? PlanItem.of(other, linked: i.linked)
                : i,
        ], saying: l.swapped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final items = provider.program?.listOf(day) ?? const <PlanItem>[];
    final sets = items.fold(0, (sum, i) => sum + i.sets);
    return Scaffold(
      backgroundColor: World.night.field,
      bottomNavigationBar: items.isEmpty
          ? null
          : Foot(World.night, [
              Expanded(
                child: BigButton(
                  provider.active == null ? l.startDay(day) : l.carryOn,
                  quiet: true,
                  color: World.done.field,
                  ink: World.done.ink,
                  onPressed: () => openWorkout(context, day: day, items: items),
                ),
              ),
            ]),
      body: InWorld(
        World.night,
        child: SafeArea(
          bottom: false,
          child: ReorderableListView.builder(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            buildDefaultDragHandles: false,
            proxyDecorator: (child, _, _) => Transform.scale(
              scale: 1.03,
              child: Material(type: MaterialType.transparency, child: child),
            ),
            onReorderStart: (_) => HapticFeedback.mediumImpact(),
            onReorderItem: (from, to) {
              if (to == from) return;
              final moved = [...items];
              moved.insert(to, moved.removeAt(from));
              _save(context, moved, saying: l.moved);
            },
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TopIcon(
                  'back',
                  MaterialLocalizations.of(context).backButtonTooltip,
                  () => Navigator.maybePop(context),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                l.dayName(day),
                                textScaler: MediaQuery.textScalerOf(
                                  context,
                                ).clamp(maxScaleFactor: 1.2),
                                style: askStyle(l, 56),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              items.isEmpty
                                  ? l.emptyDay
                                  : l.listed([
                                      l.exerciseCount(items.length),
                                      l.setCount(sets),
                                      l.about(l.minutes(minutesFor(items))),
                                    ]),
                              style: const TextStyle(fontSize: 20, height: 1.3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      BodyMap(
                        levelsOf([for (final i in items) i.exercise]),
                        height: 124,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            footer: Padding(
              padding: EdgeInsets.only(top: items.isEmpty ? 0 : 10),
              child: context.watch<PlusService>().locked
                  ? PlusRow(l.changeDay, l.changeDayNote, art: 'pen')
                  : BigButton(
                      l.addExercise,
                      quiet: true,
                      color: World.night.raised,
                      onPressed: () => _add(context, items),
                    ),
            ),
            itemCount: items.length,
            itemBuilder: (context, i) => _row(context, l, provider, items, i),
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l,
    WorkoutProvider provider,
    List<PlanItem> items,
    int i,
  ) {
    final item = items[i];
    final before = i > 0 && items[i - 1].linked;
    final paired = item.linked || before;
    final world = paired ? World.move : World.night;
    return Padding(
      key: ValueKey(item.exercise),
      padding: EdgeInsets.only(bottom: item.linked ? 0 : 3),
      child: InWorld(
        world,
        paint: false,
        child: Material(
          color: paired ? world.field : world.raised,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(
              before
                  ? 0
                  : i == 0
                  ? 26
                  : 8,
            ),
            bottom: Radius.circular(
              item.linked
                  ? 0
                  : i == items.length - 1
                  ? 26
                  : 8,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: world.ink),
            child: Row(
              children: [
                Expanded(
                  child: ExerciseRow(
                    item.exercise,
                    note: l.listed([
                      planWords(l, item, provider.lastWeight(item.exercise)),
                      if (item.linked) l.superset,
                    ]),
                    onTap: () => _edit(context, items, item),
                  ),
                ),
                if (!context.watch<PlusService>().locked)
                  Semantics(
                    label: l.moveRow(nameOf(l, item.exercise)),
                    child: ReorderableDragStartListener(
                      index: i,
                      child: SizedBox(
                        width: 60,
                        height: 72,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var k = 0; k < 3; k++)
                              Container(
                                width: 24,
                                height: 4,
                                margin: const EdgeInsets.symmetric(
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: world.ink,
                                  borderRadius: BorderRadius.circular(1),
                                ),
                              ),
                          ],
                        ),
                      ),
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

enum _Ask { see, remove }

/// The numbers of one exercise, and what else can be done with it.
class _ItemSheet extends StatefulWidget {
  final DayKind day;
  final String exercise;

  const _ItemSheet(this.day, this.exercise);

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  bool _swapping = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final items = provider.program!.listOf(widget.day);
    final at = items.indexWhere((i) => i.exercise == widget.exercise);
    if (at < 0) return const SizedBox.shrink();
    final item = items[at];
    if (_swapping) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              l.sameMuscles,
              style: TextStyle(fontSize: 19, color: World.night.quiet),
            ),
          ),
          Panel.rows(
            children: [
              for (final key in similarTo(item.exercise))
                if (!items.any((i) => i.exercise == key))
                  ExerciseRow(
                    key,
                    note: l.muscles(mainMuscles(key)),
                    onTap: () => Navigator.pop(context, key),
                  ),
              ItemRow(
                title: l.allExercises,
                onTap: () async {
                  final key = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (_) => const LibraryScreen(pick: true),
                    ),
                  );
                  if (key == null || !context.mounted) return;
                  // One that is there already stays where it is.
                  Navigator.pop(
                    context,
                    items.any((i) => i.exercise == key) ? null : key,
                  );
                },
              ),
            ],
          ),
        ],
      );
    }
    void set(PlanItem to) => provider.saveProgram(
      provider.program!.withList(widget.day, [
        for (final (i, other) in items.indexed) i == at ? to : other,
      ]),
    );
    final load = exerciseOf(item.exercise).load, held = load.timed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel.rows(
          children: [
            CountRow(
              label: l.sets,
              value: item.sets.toDouble(),
              onChanged: (v) => set(item.copyWith(sets: v.round())),
            ),
            CountRow(
              label: l.countOf(load),
              value: item.reps.toDouble(),
              text: held ? clock(item.reps) : null,
              min: held ? load.min * load.unit : 1,
              max: held ? load.max * load.unit : 100,
              step: held ? load.step * load.unit : 1,
              onChanged: (v) => set(item.copyWith(reps: v.round())),
            ),
            CountRow(
              label: l.rest,
              value: item.rest.toDouble(),
              text: clock(item.rest),
              min: 0,
              max: 600,
              step: 15,
              onChanged: (v) => set(item.copyWith(rest: v.round())),
            ),
            if (at < items.length - 1)
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                title: Text(
                  l.superset,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  l.straightOnTo(nameOf(l, items[at + 1].exercise)),
                  style: TextStyle(fontSize: 17, color: World.night.quiet),
                ),
                value: item.linked,
                onChanged: (on) => set(item.copyWith(linked: on)),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (i, (label, tap)) in [
              (l.seeIt, () => Navigator.pop(context, _Ask.see)),
              (l.swap, () => setState(() => _swapping = true)),
              (l.remove, () => Navigator.pop(context, _Ask.remove)),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: BigButton(
                  label,
                  quiet: true,
                  color: World.night.deeper,
                  onPressed: tap,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
