import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../figure/figure.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../models/workout.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/tutorial_service.dart';
import '../../utils/dates.dart';
import '../../utils/world.dart';
import '../../widgets/dock.dart';
import '../../widgets/tutorial/tutorial_steps.dart';
import '../../widgets/ui.dart';
import '../fitness_tracker/week_detail_screen.dart';
import '../fitness_tracker/week_list_screen.dart';
import '../habit_tracker/habit_scene.dart';
import 'day_screen.dart';
import 'done_screen.dart';
import 'exercise_screen.dart';
import 'library_screen.dart';
import 'live_screen.dart';
import 'new_program_screen.dart';
import 'past_workouts_screen.dart';
import 'workout_bits.dart';

/// The week of training, and what today has in it.
class WorkoutTab extends StatefulWidget {
  const WorkoutTab({super.key});

  @override
  State<WorkoutTab> createState() => _WorkoutTabState();
}

class _WorkoutTabState extends State<WorkoutTab> with WidgetsBindingObserver {
  final _mainKey = GlobalKey();
  final _pet = Pet(x: 0, y: 0, scale: 0.72, instead: 'bed')
    ..be(Habitually.sleep, item: 'bed');

  var _today = DateTime.now();

  /// The day of this week that is looked at.
  late DateTime _day = _today;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    TutorialService.instance.pendingTab.addListener(_onPendingTab);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TutorialService.instance.pendingTab.removeListener(_onPendingTab);
    _pet.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = DateTime.now();
    if (state != AppLifecycleState.resumed || isSameDay(now, _today)) return;
    setState(() => _today = _day = now);
  }

  void _onPendingTab() {
    if (TutorialService.instance.pendingTab.value != TabId.fitness) return;
    TutorialService.instance.clearPending(TabId.fitness);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _mainKey.currentContext == null) return;
      showCoachMarks(
        context: context,
        targets: fitnessTargets(context: context, mainKey: _mainKey),
        onSeen: () => TutorialService.instance.markSeen(TabId.fitness),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final program = provider.program;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.move.field,
        body: InWorld(
          World.move,
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                24 + Dock.spaceOf(context),
              ),
              children: program == null
                  ? _without(l, provider)
                  : _week(l, provider, program),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(AppLocalizations l, String title, String note) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.2),
            style: askStyle(l, 56),
          ),
        ),
        const SizedBox(height: 8),
        Text(note, style: const TextStyle(fontSize: 20, height: 1.3)),
      ],
    ),
  );

  // ── Without a program ──

  List<Widget> _without(AppLocalizations l, WorkoutProvider provider) => [
    _title(l, l.makeYourWeek, l.makeYourWeekNote),
    const SizedBox(height: 16),
    Center(
      child: BodyMap(
        levelsOf([
          for (final item in Program.suggested(Kit.gym)[DayKind.full]!)
            item.exercise,
        ]),
        height: 262,
      ),
    ),
    const SizedBox(height: 16),
    BigButton(
      l.makeYourWeek,
      key: _mainKey,
      onPressed: () => open(context, const NewProgramScreen()),
    ),
    const SizedBox(height: 6),
    BigButton(
      provider.active == null ? l.startEmpty : l.carryOn,
      quiet: true,
      onPressed: () => openWorkout(context),
    ),
    const SizedBox(height: 18),
    _links(l),
  ];

  // ── The week ──

  List<Widget> _week(
    AppLocalizations l,
    WorkoutProvider provider,
    Program program,
  ) {
    final today = isSameDay(_day, _today);
    final active = today ? provider.active : null;
    final done = active == null ? provider.finishedOn(_day) : null;
    final shown = active ?? done;
    // What was done counts for more than what was planned.
    final kind = shown == null ? program.on(_day) : shown.day;
    final items = shown == null
        ? program.listOf(program.on(_day))
        : provider.itemsOf(shown);
    final resting = shown == null && kind == DayKind.rest;
    final note = resting
        ? (today ? l.restNote : '')
        : done != null
        ? l.listed([
            l.minutes(provider.minutesOf(done)),
            l.setCount(provider.setsOf(done.id).length),
          ])
        : items.isEmpty
        ? l.emptyDay
        : l.listed([
            l.exerciseCount(items.length),
            l.about(l.minutes(minutesFor(items))),
          ]);
    return [
      _title(
        l,
        resting
            ? (today ? l.dayToday(DayKind.rest) : l.restOn(_day))
            : today
            ? l.dayToday(kind)
            : l.dayOn(kind, _day),
        note,
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 266,
        child: resting
            ? _asleep(l)
            : Center(
                child: BodyMap(
                  levelsOf([for (final i in items) i.exercise]),
                  height: 262,
                ),
              ),
      ),
      const SizedBox(height: 12),
      _strip(l, provider, program),
      const SizedBox(height: 10),
      BigButton(
        key: _mainKey,
        done != null
            ? l.seeDone
            : active != null
            ? l.carryOn
            : !today && resting
            ? l.changeDay
            : !today
            ? l.seeExercises
            : resting
            ? l.trainAnyway
            : l.startDay(kind!),
        onPressed: () => done != null
            ? open(context, DoneScreen(done.id))
            : !today && resting
            ? _pickKind(l, provider, program)
            : !today
            ? open(context, DayScreen(kind!))
            : openWorkout(
                context,
                day: resting ? null : kind,
                items: resting ? const [] : items,
              ),
      ),
      const SizedBox(height: 14),
      for (final item in items)
        ExerciseRow(
          item.exercise,
          note: planWords(l, item, provider.lastWeight(item.exercise)),
          trailing: shown == null ? null : _progress(l, provider, shown, item),
          onTap: () => open(context, ExerciseScreen(item.exercise)),
        ),
      const SizedBox(height: 18),
      _links(l, kind: resting ? null : kind, provider: provider),
    ];
  }

  Widget _asleep(AppLocalizations l) => LayoutBuilder(
    builder: (context, box) {
      _pet
        ..x = box.maxWidth / 2
        ..y = box.maxHeight - 30;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          // The hill runs to both edges of the screen.
          Positioned(
            left: -16,
            right: -16,
            top: 0,
            bottom: 0,
            child: CustomPaint(
              painter: HabitGround(World.move, 62, mirror: l.isArabic),
            ),
          ),
          Positioned.fill(child: PetView(_pet)),
        ],
      );
    },
  );

  Widget _progress(
    AppLocalizations l,
    WorkoutProvider provider,
    Workout workout,
    PlanItem item,
  ) {
    final done = provider.doneIn(workout, item.exercise);
    return done >= item.sets
        ? Semantics(label: l.done, child: const AppIcon('check', size: 26))
        : Text(
            '\u2066$done/${item.sets}\u2069',
            semanticsLabel: l.doneOf(done, item.sets),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          );
  }

  Widget _strip(AppLocalizations l, WorkoutProvider provider, Program program) {
    final sunday = sundayOf(_today);
    return Row(
      children: [
        for (var d = 0; d < 7; d++) ...[
          if (d > 0) const SizedBox(width: 3),
          Expanded(child: _stripDay(l, provider, program, addDays(sunday, d))),
        ],
      ],
    );
  }

  Widget _stripDay(
    AppLocalizations l,
    WorkoutProvider provider,
    Program program,
    DateTime date,
  ) {
    const world = World.move;
    final d = date.weekday % 7;
    final chosen = isSameDay(date, _day);
    final today = isSameDay(date, _today);
    final done = provider.finishedOn(date);
    final kind = done == null ? program.on(date) : done.day;
    final ink = chosen ? world.field : world.ink;
    final name = kind == null ? l.workoutName(null) : l.dayShort(kind);
    Widget line(String text, FontWeight weight) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          fontSize: 16,
          height: 1.2,
          fontWeight: weight,
          color: ink,
        ),
      ),
    );
    return Pressable(
      radius: 8,
      selected: chosen,
      label: l.listed([
        l.weekdays[d],
        kind == null ? l.workoutName(null) : l.dayName(kind),
        if (done != null) l.done,
      ]),
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _day = date);
      },
      child: Container(
        height: 86,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: chosen
              ? world.ink
              : kind == DayKind.rest
              ? world.light
              : world.deep,
          borderRadius: BorderRadiusDirectional.horizontal(
            start: Radius.circular(d == 0 ? 24 : 8),
            end: Radius.circular(d == 6 ? 24 : 8),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            line(l.weekdaysShort[d], FontWeight.w400),
            line(name, FontWeight.w800),
            const SizedBox(height: 2),
            SizedBox(
              height: 20,
              child: done != null
                  ? AppIcon('check', size: 20, color: ink)
                  : today
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: ink,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  /// Gives the day another purpose, this week and every week.
  Future<void> _pickKind(
    AppLocalizations l,
    WorkoutProvider provider,
    Program program,
  ) async {
    final at = _day.weekday % 7;
    final kind = await showSheet<DayKind>(
      context,
      Builder(
        builder: (sheet) => Panel.rows(
          children: [
            for (final kind in program.split.kinds)
              ItemRow(
                title: l.dayName(kind),
                trailing: program.days[at] == kind
                    ? const AppIcon('check', size: 24)
                    : const SizedBox.shrink(),
                onTap: () => Navigator.pop(sheet, kind),
              ),
          ],
        ),
      ),
      title: l.weekdays[at],
    );
    if (kind == null || kind == program.days[at] || !mounted) return;
    await provider.saveProgram(
      program.copyWith(
        days: [
          for (final (i, was) in program.days.indexed) i == at ? kind : was,
        ],
      ),
    );
    if (!mounted) return;
    showMessage(
      context,
      '${l.weekdays[at]}: ${l.dayName(kind)}',
      onUndo: () => provider.saveProgram(program),
    );
  }

  Widget _links(
    AppLocalizations l, {
    DayKind? kind,
    WorkoutProvider? provider,
  }) {
    final sunday = sundayOf(_today);
    final week = context
        .watch<FitnessProvider>()
        .weeks
        .where((w) => isSameDay(w.startDate, sunday))
        .firstOrNull;
    final program = provider?.program;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel.rows(
          children: [
            if (kind != null)
              ItemRow(
                title: l.changeDay,
                subtitle: l.dayName(kind),
                onTap: () => open(context, DayScreen(kind)),
              ),
            if (program != null) ...[
              ItemRow(
                title:
                    '${l.weekdays[_day.weekday % 7]}: '
                    '${l.dayName(program.on(_day))}',
                subtitle: l.dayIsFor,
                onTap: () => _pickKind(l, provider!, program),
              ),
              ItemRow(
                title: l.newProgram,
                subtitle: l.splitName(program.split),
                onTap: () => open(context, const NewProgramScreen()),
              ),
            ],
            ItemRow(
              title: l.allExercises,
              onTap: () => open(context, const LibraryScreen()),
            ),
            ItemRow(
              title: l.pastWorkouts,
              onTap: () => open(context, const PastWorkoutsScreen()),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Panel.rows(
          children: [
            if (week != null)
              ItemRow(
                title: l.thisWeek,
                subtitle: l.weekContents,
                onTap: () => open(context, WeekDetailScreen(week: week)),
              ),
            ItemRow(
              title: l.weeklyRecords,
              onTap: () => open(context, const WeekListScreen()),
            ),
          ],
        ),
      ],
    );
  }
}
