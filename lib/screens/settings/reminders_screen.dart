import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/habit_provider.dart';
import '../../services/fasting_service.dart';
import '../../services/notification_service.dart';
import '../../services/parts.dart';
import '../../services/reminder_schedule.dart';
import '../../utils/dates.dart';
import '../../utils/habit_icons.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../fasting/fasting_settings_screen.dart';
import '../habit_tracker/habit_scene.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

Quiet? get quietNow => NotificationService.instance.quiet;

String clockOf(int minutes) => clockTime(DateTime(2000, 1, 1, 0, minutes));

bool _shows(AppPart part) => Parts.instance.shows(part);

bool get _waterRings =>
    NotificationService.instance.isEnabled && _shows(AppPart.water);

List<Habit> _habitsOf(HabitProvider habits) =>
    _shows(AppPart.habits) ? habits.habits : const [];

/// How many things ring: water, each habit with a time, and the two of a fast.
/// Nothing does in a part that is hidden.
int reminderCountOf(HabitProvider habits, FastingService fasting) =>
    (_waterRings ? 1 : 0) +
    _habitsOf(habits).where((h) => h.reminderMinutes != null).length +
    (fasting.enabled && fasting.warnBefore != null ? 1 : 0) +
    (fasting.enabled && fasting.iftarReminder ? 1 : 0);

typedef _Ring = ({
  int at,
  String time,
  String title,
  String? note,
  World world,
  String art,
  VoidCallback onTap,
});

/// The day with everything that rings, and the quiet night under it. The edge
/// of the night is pulled to where the quiet starts.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  /// The edge moves through the quarters of an hour from 20:00 to midnight,
  /// and one further is no quiet at all.
  static const _first = 20 * 60, _quarter = 15, _gap = 8.0, _none = 17;

  final _sleeper = Pet(
    x: 276,
    y: 158,
    scale: 0.74,
    shadow: false,
    instead: 'moon',
    insteadSize: 0.56,
  )..be(Habitually.sleep);

  late int _step = _stepOf(quietNow);
  late int _until = quietNow?.until ?? 7 * 60;
  double _pulled = 0;
  int _from = 0;

  static int _stepOf(Quiet? quiet) => quiet == null
      ? _none
      // Midnight is the last step, not the first.
      : (((quiet.from == 0 ? 24 * 60 : quiet.from) - _first) ~/ _quarter).clamp(
          0,
          _none - 1,
        );

  Quiet? get _quiet => _step == _none
      ? null
      : (from: (_first + _step * _quarter) % (24 * 60), until: _until);

  @override
  void dispose() {
    _sleeper.dispose();
    super.dispose();
  }

  // ── Changes ──

  Future<void> _saveQuiet() async {
    final habits = context.read<HabitProvider>();
    await NotificationService.instance.setQuiet(_quiet);
    await habits.initialize();
  }

  void _moveTo(int step) {
    step = step.clamp(0, _none);
    if (step == _step) return;
    HapticFeedback.selectionClick();
    setState(() => _step = step);
  }

  Future<void> _askUntil(AppLocalizations l) async {
    final answer = await askTime(
      context,
      title: l.quietUntil,
      at: _until,
      min: 4,
      max: 11,
      world: World.night,
    );
    if (answer?.at case final at?) {
      setState(() => _until = at);
      await _saveQuiet();
    }
  }

  /// A reminder is only on when the phone lets it show.
  Future<bool> _allowed() async {
    if (await NotificationService.instance.requestPermissions()) return true;
    if (mounted) {
      showMessage(
        context,
        AppLocalizations.of(context).notificationsPermissionDenied,
      );
    }
    return false;
  }

  Future<void> _setWater(bool on) async {
    final l = AppLocalizations.of(context);
    final done = await NotificationService.instance.setEnabled(on);
    if (!mounted) return;
    setState(() {});
    if (!done) return showMessage(context, l.notificationsPermissionDenied);
    if (!on) {
      showMessage(
        context,
        l.willNotRing(l.water),
        onUndo: () => _setWater(true),
      );
    }
  }

  Future<void> _askHabit(Habit habit) async {
    final l = AppLocalizations.of(context);
    final habits = context.read<HabitProvider>();
    final was = habit.reminderMinutes;
    final answer = await askTime(
      context,
      title: habit.name,
      at: was ?? 18 * 60,
      remove: was == null ? null : l.remove,
      world: habitWorld(habit),
    );
    if (answer == null || answer.at == was || !mounted) return;
    final at = answer.at;
    if (at != null && !await _allowed()) return;
    if (!mounted) return;
    showMessage(
      context,
      at == null ? l.willNotRing(habit.name) : '${habit.name} ${clockOf(at)}',
      onUndo: () =>
          habits.saveHabit(habit.copyWith(reminderMinutes: () => was)),
    );
    await habits.saveHabit(habit.copyWith(reminderMinutes: () => at));
  }

  Future<void> _askWater(AppLocalizations l) async {
    final remove = await showSheet<bool>(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                l.waterRingsNote,
                style: const TextStyle(fontSize: 20, height: 1.35),
              ),
            ),
            const SizedBox(height: 18),
            BigButton(l.remove, onPressed: () => Navigator.pop(sheet, true)),
          ],
        ),
      ),
      title: l.water,
      world: World.water,
    );
    if (remove == true) await _setWater(false);
  }

  Future<void> _add(List<Habit> silent, bool fastSilent) async {
    final l = AppLocalizations.of(context);
    final pick = await showSheet<VoidCallback>(
      context,
      Builder(
        builder: (sheet) {
          ItemRow row(String art, String title, VoidCallback then) => ItemRow(
            art: art,
            title: title,
            onTap: () => Navigator.pop(sheet, then),
          );
          return Panel.rows(
            children: [
              if (!NotificationService.instance.isEnabled &&
                  _shows(AppPart.water))
                row('glass', l.water, () => _setWater(true)),
              for (final habit in silent)
                row(
                  habitArt(habit.icon, habit.name),
                  habit.name,
                  () => _askHabit(habit),
                ),
              if (fastSilent)
                row(
                  'lantern',
                  l.fasting,
                  () => open(context, const FastingSettingsScreen()),
                ),
            ],
          );
        },
      ),
      title: l.remindMeAbout,
    );
    if (mounted) pick?.call();
  }

  // ── Looks ──

  List<_Ring> _rings(
    AppLocalizations l,
    List<Habit> habits,
    FastingService fasting,
  ) {
    final today = addDays(DateTime.now(), 0);
    final drinks =
        fasting.drinkTimes(today) ?? waterTimes(today, quiet: _quiet);
    final fast = fasting.timesFor(today);
    int minutes(DateTime t) => t.hour * 60 + t.minute;
    void toFasting() => open(context, const FastingSettingsScreen());
    return [
      if (_waterRings && drinks.isNotEmpty)
        (
          at: minutes(drinks.first),
          time: l.timesADay(drinks.length),
          title: l.water,
          note: '${clockTime(drinks.first)} – ${clockTime(drinks.last)}',
          world: World.water,
          art: 'glass',
          onTap: () => _askWater(l),
        ),
      for (final habit in habits)
        if (habit.reminderMinutes case final at?)
          (
            at: at,
            time: clockOf(at),
            title: habit.name,
            note: isQuiet(_quiet, at) ? l.ringsAt(clockOf(_until)) : null,
            // The day itself has the colour of calm.
            world: switch (habitWorld(habit)) {
              World.calm => World.done,
              final world => world,
            },
            art: habitArt(habit.icon, habit.name),
            onTap: () => _askHabit(habit),
          ),
      if (fasting.enabled)
        for (final (at, title) in [
          if (fasting.warnBefore case final before?)
            (
              fast.suhoorEnds.subtract(Duration(minutes: before)),
              l.beforeSuhoorEnds,
            ),
          if (fasting.iftarReminder) (fast.iftar, l.atIftar),
        ])
          (
            at: minutes(at),
            time: clockTime(at),
            title: title,
            note: l.fasting,
            world: World.wine,
            art: 'lantern',
            onTap: toFasting,
          ),
    ]..sort((a, b) => a.at.compareTo(b.at));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    final fasting = context.watch<FastingService>();
    context.watch<Parts>();
    final rings = _rings(l, _habitsOf(provider), fasting);
    final silent = [
      for (final h in _habitsOf(provider))
        if (h.reminderMinutes == null) h,
    ];
    final fastSilent =
        _shows(AppPart.fasting) &&
        (!fasting.enabled ||
            (fasting.warnBefore == null && !fasting.iftarReminder));
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final night = 284 - _step * _gap + inset;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.calm.field,
        // Keeps messages above the night.
        bottomNavigationBar: const SizedBox.shrink(),
        body: InWorld(
          World.calm,
          child: Stack(
            children: [
              SafeArea(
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
                            () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 4),
                          TopTitle(l.reminders),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(20, 6, 20, night + 34),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                            child: Semantics(
                              header: true,
                              child: Text(
                                l.thingsRing(
                                  reminderCountOf(provider, fasting),
                                ),
                                textScaler: MediaQuery.textScalerOf(
                                  context,
                                ).clamp(maxScaleFactor: 1.2),
                                style: askStyle(l, 42),
                              ),
                            ),
                          ),
                          for (final (i, ring) in rings.indexed) ...[
                            _RingRow(ring, first: i == 0),
                            const SizedBox(height: 3),
                          ],
                          _addRow(
                            l,
                            only: rings.isEmpty,
                            onTap: () => _add(silent, fastSilent),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                // The handle stands half over the edge.
                height: max(0, night + 26),
                child: _night(l),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addRow(
    AppLocalizations l, {
    required bool only,
    required VoidCallback onTap,
  }) => Pressable(
    onTap: onTap,
    scale: 0.985,
    child: Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: World.calm.deep,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(only ? 28 : 8),
          bottom: const Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          const AppIcon('plus', size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l.addOne,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _night(AppLocalizations l) {
    final quiet = _quiet;
    String say(int step) => step >= _none
        ? l.noQuiet
        : clockOf((_first + step * _quarter) % (24 * 60));
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onVerticalDragStart: (_) {
        _pulled = 0;
        _from = _step;
        _sleeper.kick(Joint.sq, -1);
      },
      onVerticalDragUpdate: (d) {
        _pulled += d.delta.dy;
        _moveTo(_from + (_pulled / _gap).round());
      },
      onVerticalDragEnd: (_) => _saveQuiet(),
      onVerticalDragCancel: () {
        if (_step != _from) _saveQuiet();
      },
      child: InWorld(
        World.night,
        paint: false,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              top: 26,
              child: ColoredBox(color: World.night.field),
            ),
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              height: 420,
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    Positioned.fill(
                      top: 120,
                      child: CustomPaint(
                        painter: HabitGround(
                          World.night,
                          270,
                          mirror:
                              Directionality.of(context) == TextDirection.rtl,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: PetView(_sleeper..x = box.maxWidth - 114),
                    ),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              top: 50,
              start: 24,
              end: 24,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: quiet == null
                    ? SizedBox(
                        width: 210,
                        child: Text(
                          l.pullForQuiet,
                          style: const TextStyle(
                            fontSize: 21,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : Pressable(
                        onTap: () => _askUntil(l),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                l.quietFrom(clockOf(quiet.from)),
                                style: const TextStyle(
                                  fontSize: 27,
                                  height: 1.25,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: World.night.ink,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Text(
                                l.untilTime(clockOf(quiet.until)),
                                style: const TextStyle(
                                  fontSize: 20,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: Semantics(
                slider: true,
                label: l.quietStarts,
                value: say(_step),
                increasedValue: say(min(_step + 1, _none)),
                decreasedValue: say(max(_step - 1, 0)),
                onIncrease: () {
                  _moveTo(_step + 1);
                  _saveQuiet();
                },
                onDecrease: () {
                  _moveTo(_step - 1);
                  _saveQuiet();
                },
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: Center(
                    child: Container(
                      width: 84,
                      height: 32,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: World.done.field,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.symmetric(
                            horizontal: BorderSide(
                              color: World.done.ink,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingRow extends StatelessWidget {
  final _Ring ring;
  final bool first;

  const _RingRow(this.ring, {required this.first});

  @override
  Widget build(BuildContext context) => InWorld(
    ring.world,
    paint: false,
    child: Pressable(
      onTap: ring.onTap,
      scale: 0.985,
      child: Container(
        constraints: const BoxConstraints(minHeight: 80),
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 18, 8),
        decoration: BoxDecoration(
          color: ring.world.field,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? 28 : 8),
            bottom: const Radius.circular(8),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  ring.time,
                  style: const TextStyle(
                    fontSize: 38,
                    height: 1,
                    letterSpacing: -1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ring.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 23,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (ring.note case final note?)
                    Text(
                      note,
                      style: const TextStyle(fontSize: 17, height: 1.3),
                    ),
                ],
              ),
            ),
            // Large words need the room more than the drawing does.
            if (MediaQuery.textScalerOf(context).scale(10) < 13.5) ...[
              const SizedBox(width: 8),
              ObjectArt(ring.art, size: 58),
            ],
          ],
        ),
      ),
    ),
  );
}
