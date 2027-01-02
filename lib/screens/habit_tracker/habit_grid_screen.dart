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
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/habit_icons.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import 'habit_editor_screen.dart';
import 'habit_screen.dart';
import 'mood_sleep_screen.dart';

/// How a habit has been going: in a row, this week, or of the last month.
String habitRun(
  AppLocalizations l,
  HabitProvider provider,
  Habit habit,
  DateTime today,
) {
  final streak = provider.streaks[habit.id] ?? 0;
  if (habit.isWeekly) {
    return l.timesThisWeek(
      provider.timesInWeek(habit.id, today),
      habit.weeklyTarget,
    );
  }
  if (streak > 1) return l.streakDays(streak);
  final (:done, :of) = provider.lastMonth(habit);
  return of < 7 ? '' : l.doneOfLast(done, of);
}

/// Logs [amount] on [date] and says so, with the way back.
Future<void> logHabit(
  BuildContext context,
  Habit habit,
  DateTime date,
  int amount, {
  String? when,
}) async {
  final l = AppLocalizations.of(context);
  final provider = context.read<HabitProvider>();
  final was = provider.progressOn(habit, date);
  if (amount == was) return;
  HapticFeedback.lightImpact();
  if (!isPrayer(habit.icon, habit.name)) {
    Sounds.play(switch (amount) {
      _ when amount < was => Sound.undo,
      _ when amount < habit.target => Sound.pop,
      _ => Sound.done,
    });
  }
  await provider.setAmount(habit, date, amount);
  if (!context.mounted) return;
  final name = when ?? habit.name;
  showMessage(
    context,
    amount >= habit.target
        ? l.habitLogged(name)
        : amount > 0
        ? l.habitSoFar(name, l.amountOf(amount, habit.target, habit.unit))
        : l.notDone(name),
    onUndo: () => provider.setAmount(habit, date, was),
  );
}

/// The habits of the day as bands that are filled, or the last month of each.
class HabitGridScreen extends StatefulWidget {
  final DateTime Function() clock;

  /// Opens on the month.
  final bool month;

  const HabitGridScreen({
    super.key,
    this.clock = DateTime.now,
    this.month = false,
  });

  @override
  State<HabitGridScreen> createState() => _HabitGridScreenState();
}

class _HabitGridScreenState extends State<HabitGridScreen>
    with WidgetsBindingObserver {
  static const _gap = 3.0, _footer = 56.0;

  late bool _month = widget.month;
  late DateTime _today = _now;
  DateTime get _now => FastingService.instance.dayOf(widget.clock());

  late final _pet = Pet(
    x: 62,
    y: 112,
    scale: 0.36,
    flip: true,
    instead: null,
    shadow: false,
  )..be(Habitually.sit);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (mounted) context.read<HabitProvider>().initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pet.dispose();
    super.dispose();
  }

  /// The app may come back on a later day than it left.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || isSameDay(_today, _now)) return;
    setState(() => _today = _now);
    context.read<HabitProvider>().initialize(); // Streaks count from today.
  }

  void _openHabit(Habit habit) => open(context, HabitScreen(habit.id));

  Future<void> _log(Habit habit, int amount) async {
    if (amount >= habit.target && !isPrayer(habit.icon, habit.name)) {
      _pet.act(PetAct.cheer);
    }
    await logHabit(context, habit, _today, amount);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    bool done(Habit h) => provider.isHabitCompletedOnDate(h.id, _today);
    int rank(Habit h) => (done(h) ? 2 : 0) + (isPrayer(h.icon, h.name) ? 1 : 0);

    final all = provider.habits;
    final due = {for (final h in provider.habitsFor(_today)) h.id};
    final today = [
      for (final h in all)
        if (due.contains(h.id)) h,
    ];
    final order = {for (final (i, h) in today.indexed) h.id: i};
    // What is left comes first, and by its time. Equals keep their order.
    today.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      final byTime = (a.reminderMinutes ?? 1440).compareTo(
        b.reminderMinutes ?? 1440,
      );
      return byTime != 0 ? byTime : order[a.id]!.compareTo(order[b.id]!);
    });
    final shown = _month ? all : today;
    final sits =
        !_month &&
        shown.isNotEmpty &&
        !isPrayer(shown.first.icon, shown.first.name);

    return Scaffold(
      backgroundColor: World.night.field,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TopIcon(
                    'back',
                    MaterialLocalizations.of(context).backButtonTooltip,
                    () => Navigator.pop(context),
                  ),
                  TopIcon(
                    'moon',
                    l.moodAndSleep,
                    () => open(context, MoodSleepScreen(selectedDate: _today)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Column(
                    children: [
                      SizedBox(
                        height: 60,
                        child: Padding(
                          // Large text shrinks before it reaches him.
                          padding: const EdgeInsetsDirectional.only(
                            start: 10,
                            end: 120,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Row(
                              children: [
                                _tab(l.today, !_month, false),
                                _tab(l.month, _month, true),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: !provider.loaded
                            ? const SizedBox.shrink()
                            : LayoutBuilder(
                                builder: (context, box) =>
                                    _bands(l, provider, shown, done, box),
                              ),
                      ),
                    ],
                  ),
                  if (sits && provider.loaded)
                    PositionedDirectional(
                      end: 12,
                      top: -52,
                      width: 130,
                      height: 113,
                      child: IgnorePointer(
                        child: ClipRect(child: PetView(_pet)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(String name, bool on, bool month) => Pressable(
    label: name,
    selected: on,
    onTap: on ? null : () => setState(() => _month = month),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Text(
        name,
        style: TextStyle(
          fontSize: 34,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: on ? World.night.ink : World.night.quiet,
        ),
      ),
    ),
  );

  Widget _bands(
    AppLocalizations l,
    HabitProvider provider,
    List<Habit> shown,
    bool Function(Habit) done,
    BoxConstraints box,
  ) {
    final below = 16 + MediaQuery.paddingOf(context).bottom;
    final room = box.maxHeight - _footer - _gap - below;
    final count = shown.length;
    final left = _month ? count : shown.where((h) => !done(h)).length;
    // What is done makes room for what is not, and a full day fills the
    // screen with it.
    final doneHeight = left > 0
        ? 50.0
        : ((room - 100) / max(1, count) - _gap).clamp(50.0, 118.0);
    final height = _month
        ? ((room - count * _gap) / max(1, count)).clamp(58.0, 104.0)
        : ((room - (count - left) * (doneHeight + _gap) - left * _gap) /
                  max(1, left))
              .clamp(64.0, 246.0);

    final others = [
      for (final h in provider.habits)
        if (!provider.habitsFor(_today).contains(h)) h,
    ];
    final away = others.length + provider.archivedHabits.length;
    final duration = Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 420,
    );

    var top = 0.0;
    final bands = <Widget>[];
    for (final (i, habit) in shown.indexed) {
      final h = !_month && done(habit) ? doneHeight : height;
      bands.add(
        AnimatedPositioned(
          key: ValueKey(habit.id),
          duration: duration,
          curve: Curves.easeInOutCubic,
          top: top,
          left: 0,
          right: 0,
          height: h,
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(i == 0 ? 34 : 8),
              bottom: const Radius.circular(8),
            ),
            child: _month
                ? _MonthBand(
                    habit,
                    today: _today,
                    height: h,
                    onTap: () => _openHabit(habit),
                  )
                : _Band(
                    habit,
                    today: _today,
                    height: h,
                    onLog: (amount) => _log(habit, amount),
                    onOpen: () => _openHabit(habit),
                    onLook: (at) => _pet.look(at),
                  ),
          ),
        ),
      );
      top += h + _gap;
    }

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: below),
      child: Column(
        children: [
          if (provider.habits.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: _first(l),
            )
          else if (shown.isEmpty)
            SizedBox(
              height: 160,
              child: Center(
                child: Text(
                  l.nothingDueToday,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            )
          else
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeInOutCubic,
              height: top,
              child: Stack(children: bands),
            ),
          Row(
            children: [
              if (provider.habits.isNotEmpty)
                Expanded(
                  child: _foot(
                    l.newHabit,
                    icon: 'plus',
                    start: true,
                    end: away == 0,
                    onTap: () => open(context, const HabitEditorScreen()),
                  ),
                ),
              if (away > 0) ...[
                if (provider.habits.isNotEmpty) const SizedBox(width: _gap),
                Expanded(
                  child: _foot(
                    others.isEmpty ? l.archived : l.notToday(others.length),
                    start: provider.habits.isEmpty,
                    end: true,
                    onTap: _drawer,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _first(AppLocalizations l) => InWorld(
    World.done,
    paint: false,
    child: Builder(
      builder: (context) => Pressable(
        label: l.firstHabit,
        radius: 34,
        onTap: () => open(context, const HabitEditorScreen()),
        child: Container(
          height: 246,
          decoration: BoxDecoration(
            color: World.done.field,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(34),
              bottom: Radius.circular(8),
            ),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIcon('plus', size: 34),
                const SizedBox(width: 10),
                Text(
                  l.firstHabit,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _foot(
    String label, {
    String? icon,
    required bool start,
    required bool end,
    required VoidCallback onTap,
  }) => Pressable(
    label: label,
    radius: 8,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: _footer),
      decoration: BoxDecoration(
        color: World.night.deep,
        borderRadius: BorderRadiusDirectional.only(
          topStart: const Radius.circular(8),
          topEnd: const Radius.circular(8),
          bottomStart: Radius.circular(start ? 26 : 8),
          bottomEnd: Radius.circular(end ? 26 : 8),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            AppIcon(icon, size: 24),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );

  void _drawer() => showSheet<void>(
    context,
    _Others(today: _today, onOpen: _openHabit),
    title: AppLocalizations.of(context).otherHabits,
  );
}

/// One habit of today. Tap for all of it, drag across for part.
class _Band extends StatefulWidget {
  final Habit habit;
  final DateTime today;
  final double height;
  final Future<void> Function(int amount) onLog;
  final VoidCallback onOpen;
  final ValueChanged<Offset?> onLook;

  const _Band(
    this.habit, {
    required this.today,
    required this.height,
    required this.onLog,
    required this.onOpen,
    required this.onLook,
  });

  @override
  State<_Band> createState() => _BandState();
}

class _BandState extends State<_Band> {
  /// How full it is under the finger, and until that is saved.
  double? _held;
  bool _dragging = false;

  Habit get _habit => widget.habit;
  bool get _counted => _habit.target > 1;

  /// What a share of the band comes to. Long amounts go in fives.
  int _amount(double share) {
    if (!_counted) return share > 0.55 ? 1 : 0;
    if (share >= 0.98) return _habit.target;
    final step = _habit.target > 20 ? 5 : 1;
    return ((share * _habit.target / step).round() * step).clamp(
      0,
      _habit.target,
    );
  }

  Future<void> _log(int amount) async {
    setState(() {
      _dragging = false;
      _held = amount / _habit.target;
    });
    widget.onLook(null);
    await widget.onLog(amount);
    if (mounted) setState(() => _held = null);
  }

  void _drag(DragUpdateDetails d, double width) {
    final side = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    final before = _amount(_held!);
    setState(() {
      _held = (_held! + d.delta.dx * side / (width * 0.85)).clamp(0.0, 1.0);
    });
    if (_amount(_held!) != before) HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    final progress = provider.progressOn(_habit, widget.today);
    final done = progress >= _habit.target;
    final world = done ? World.done : habitWorld(_habit);
    final share = _held ?? progress / _habit.target;
    final amount = _held == null ? progress : _amount(_held!);
    final run = habitRun(l, provider, _habit, widget.today);
    final partly = _counted && !done && amount > 0;
    final note = partly
        ? l.amountOf(amount, _habit.target, _habit.unit)
        : run.isNotEmpty || done
        ? run
        : _counted
        ? l.dragForPart
        : l.tapWhenDone;
    // With a screen reader it goes up and down in steps.
    final step = max(1, _habit.target ~/ 6);
    final more = _counted && !done ? min(_habit.target, progress + step) : null;
    final less = _counted && progress > 0 ? max(0, progress - step) : null;
    String say(int n) => l.amountOf(n, _habit.target, _habit.unit);
    final low = widget.height <= 74;
    final size = low ? 28.0 : (widget.height > 110 ? 54.0 : 36.0);
    final art = min(118.0, widget.height * 0.94);
    final arabic = l.isArabic;

    final name = Text(
      _habit.name,
      style: TextStyle(
        fontSize: arabic ? size * 0.84 : size,
        height: arabic ? 1.3 : 1.05,
        letterSpacing: arabic ? 0 : size * -0.03,
        fontWeight: FontWeight.w800,
      ),
    );
    final small = Text(
      note,
      style: TextStyle(
        fontSize: low ? 18 : 20,
        height: 1.25,
        fontWeight: FontWeight.w700,
      ),
    );

    return InWorld(
      world,
      paint: false,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: world == World.wine ? world.deeper : world.deep),
            TweenAnimationBuilder<double>(
              tween: Tween(end: share),
              duration: Duration(
                milliseconds:
                    _dragging || MediaQuery.disableAnimationsOf(context)
                    ? 0
                    : 260,
              ),
              curve: Curves.easeOutCubic,
              builder: (context, v, child) => FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: v,
                child: child,
              ),
              child: ColoredBox(color: world.field),
            ),
            PositionedDirectional(
              start: 20,
              end: done ? 72 : art + 16,
              top: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: low
                      ? Row(children: [name, const SizedBox(width: 12), small])
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [name, if (note.isNotEmpty) small],
                        ),
                ),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                button: true,
                checked: done,
                label: _habit.name,
                value: _counted ? '${say(progress)}, $run' : note,
                increasedValue: more == null ? null : say(more),
                decreasedValue: less == null ? null : say(less),
                onIncrease: more == null ? null : () => _log(more),
                onDecrease: less == null ? null : () => _log(less),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _log(done ? 0 : _habit.target),
                  onHorizontalDragStart: (_) {
                    setState(() {
                      _dragging = true;
                      _held = share;
                    });
                    widget.onLook(const Offset(0, 200));
                  },
                  onHorizontalDragUpdate: (d) => _drag(d, box.maxWidth),
                  onHorizontalDragEnd: (d) {
                    final speed =
                        d.velocity.pixelsPerSecond.dx *
                        (Directionality.of(context) == TextDirection.rtl
                            ? -1
                            : 1);
                    // A plain habit can be thrown to the end.
                    _log(!_counted && speed > 500 ? 1 : _amount(_held!));
                  },
                  onHorizontalDragCancel: () => setState(() {
                    _dragging = false;
                    _held = null;
                  }),
                ),
              ),
            ),
            PositionedDirectional(
              end: 8,
              top: 0,
              bottom: 0,
              width: done ? 64 : max(64, art),
              child: Pressable(
                label: l.itsMonth(_habit.name),
                onTap: widget.onOpen,
                child: done
                    ? const Center(child: AppIcon('check', size: 28))
                    : Align(
                        alignment: low
                            ? Alignment.center
                            : Alignment.bottomCenter,
                        child: ObjectArt(
                          habitArt(_habit.icon, _habit.name),
                          size: art,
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

/// The last 30 days of one habit, cut out of its band.
class _MonthBand extends StatelessWidget {
  final Habit habit;
  final DateTime today;
  final double height;
  final VoidCallback onTap;

  const _MonthBand(
    this.habit, {
    required this.today,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    final world = habitWorld(habit);
    final (:done, :of) = provider.lastMonth(habit);
    final tall = height > 74;
    return InWorld(
      world,
      child: Pressable(
        label:
            '${l.itsMonth(habit.name)}, '
            '${of == 0 ? l.newWord : l.doneOfLast(done, of)}',
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          habit.name,
                          style: TextStyle(
                            fontSize: tall ? 28 : 22,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      of == 0 ? l.newWord : l.doneOf(done, of),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: tall ? 30 : 16,
                width: double.infinity,
                child: CustomPaint(
                  painter: _Slats(world, [
                    for (var back = 29; back >= 0; back--)
                      provider.progressOn(habit, addDays(today, -back)) > 0 ||
                              habit.isDueOn(addDays(today, -back))
                          ? provider.progressOn(habit, addDays(today, -back)) /
                                habit.target
                          : null,
                  ], mirror: Directionality.of(context) == TextDirection.rtl),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Slats extends CustomPainter {
  final World world;

  /// How full each day was, or null for a free day.
  final List<double?> days;
  final bool mirror;

  const _Slats(this.world, this.days, {required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    final empty = Paint()
      ..color = world == World.wine ? world.deeper : world.deep;
    final full = Paint()..color = world.ink;
    final step = (size.width + 2) / days.length;
    for (final (i, day) in days.indexed) {
      final x = step * (mirror ? days.length - 1 - i : i);
      final slat = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 0, step - 2, size.height),
        const Radius.circular(3),
      );
      if (day == null) {
        canvas.drawRRect(
          slat.deflate(0.75),
          Paint()
            ..color = empty.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        continue;
      }
      canvas.drawRRect(slat, day >= 1 ? full : empty);
      if (day > 0 && day < 1) {
        canvas
          ..save()
          ..clipRRect(slat)
          ..drawRect(
            Rect.fromLTRB(
              slat.left,
              size.height * (1 - day),
              slat.right,
              size.height,
            ),
            full,
          )
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Slats old) => true;
}

/// Habits of other days, and the ones that were put away.
class _Others extends StatelessWidget {
  final DateTime today;
  final ValueChanged<Habit> onOpen;

  const _Others({required this.today, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    final due = {for (final h in provider.habitsFor(today)) h.id};
    final others = [
      for (final h in provider.habits)
        if (!due.contains(h.id)) h,
    ];
    final archived = provider.archivedHabits;

    Widget row(Habit habit, {Widget? trailing}) => ItemRow(
      art: habitArt(habit.icon, habit.name),
      title: habit.name,
      subtitle: l.habitDays(habit.weekdays, habit.weeklyTarget),
      trailing: trailing,
      onTap: () {
        Navigator.pop(context);
        onOpen(habit);
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (others.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(l.allForToday),
          )
        else
          Panel.rows(children: [for (final h in others) row(h)]),
        if (archived.isNotEmpty) ...[
          SectionLabel(l.archived),
          Panel.rows(
            children: [
              for (final h in archived)
                row(
                  h,
                  trailing: SoftButton(
                    l.restore,
                    onPressed: () =>
                        provider.saveHabit(h.copyWith(archived: false)),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
