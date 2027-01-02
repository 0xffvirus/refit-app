import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/fasting_service.dart';
import '../../services/notification_service.dart';
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/habit_icons.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../food/add_food_screen.dart';
import '../habit_tracker/habit_grid_screen.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'fasting_settings_screen.dart';
import 'sky.dart';

/// Everything that follows the fasting day, after something about it changed.
Future<void> followFasting(BuildContext context) async {
  final water = context.read<WaterProvider>();
  final food = context.read<FoodProvider>();
  final habits = context.read<HabitProvider>();
  await water.initialize();
  await food.load();
  await habits.initialize();
  await NotificationService.instance.refresh();
}

/// A fasting day: the sun goes home, and then there is the night to eat, drink
/// and sleep in.
class FastingScreen extends StatefulWidget {
  final DateTime Function() clock;

  const FastingScreen({super.key, this.clock = DateTime.now});

  @override
  State<FastingScreen> createState() => _FastingScreenState();
}

class _FastingScreenState extends State<FastingScreen>
    with SingleTickerProviderStateMixin {
  static const _height = 636.0;

  final _pet = Pet(x: 128, y: SkyPainter.ground + 4, scale: 0.72, instead: null)
    ..be(Habitually.sit);
  late final Timer _tick;

  /// Takes the sky back to now.
  late final _back = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  /// How far from now the finger took the sky.
  final _away = ValueNotifier(Duration.zero);
  double _from = 0;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
    _back.addListener(() {
      final left = 1 - Curves.easeInOutCubic.transform(_back.value);
      _away.value = Duration(seconds: (_from * left).round());
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    _back.dispose();
    _away.dispose();
    _pet.dispose();
    super.dispose();
  }

  void _toNow() {
    _from = _away.value.inSeconds.toDouble();
    MediaQuery.disableAnimationsOf(context)
        ? _away.value = Duration.zero
        : _back.forward(from: 0);
  }

  Future<void> _setFasting(bool fasting) async {
    final l = AppLocalizations.of(context);
    final service = context.read<FastingService>();
    final today = addDays(widget.clock(), 0);
    final ramadan = service.ramadanDay(today) != null;
    final undo = await service.setFasting(today, fasting);
    if (!mounted) return;
    showMessage(
      context,
      fasting
          ? l.fastingToday
          : ramadan
          ? l.addedToMakeUp
          : l.notFastingToday,
      onUndo: () async {
        await undo();
        if (mounted) await followFasting(context);
      },
    );
    await followFasting(context);
  }

  @override
  Widget build(BuildContext context) {
    final fasting = context.watch<FastingService>();
    final l = AppLocalizations.of(context);
    final now = widget.clock();
    final today = addDays(now, 0);
    // Until dawn the sky still belongs to the evening before.
    final day = now.isBefore(fasting.timesFor(today).suhoorEnds)
        ? addDays(today, -1)
        : today;
    final times = fasting.timesFor(day);
    final next = fasting.timesFor(addDays(day, 1)).suhoorEnds;
    final ramadan = fasting.ramadanDay(today);
    final on = fasting.isFastDay(today);

    double hour(DateTime at) => at.difference(day).inSeconds / 3600;
    final hours = (
      dawn: hour(times.suhoorEnds),
      iftar: hour(times.iftar),
      next: hour(next),
    );
    return ValueListenableBuilder(
      valueListenable: _away,
      builder: (context, away, _) {
        final tones = skyTones(hours, hour(now.add(away)));
        final bright = tones[0].computeLuminance() > 0.35;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: bright
              ? SystemUiOverlayStyle.dark
              : SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: World.wine.field,
            body: InWorld(
              World.wine,
              child: Column(
                children: [
                  Container(
                    height: MediaQuery.viewPaddingOf(context).top,
                    color: tones[0],
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _sky(
                          l,
                          title: !on
                              ? l.notFastingToday
                              : ramadan != null
                              ? l.dayOfRamadan(ramadan)
                              : l.fastingToday,
                          now: now,
                          at: now.add(away),
                          tones: tones,
                          hours: hours,
                          times: times,
                          next: next,
                          // Without a fast nothing is broken at sunset.
                          fastDay: fasting.isFastDay(day),
                          fastNext: fasting.isFastDay(addDays(day, 1)),
                          earliest: fasting.isFastDay(day) || day == today
                              ? times.suhoorEnds
                              : times.iftar,
                        ),
                        _Night(
                          iftar: times.iftar,
                          next: next,
                          ramadan: ramadan != null,
                          open:
                              !fasting.isFastDay(day) ||
                              !now.isBefore(times.iftar),
                        ),
                        _Deeds(ramadan: ramadan != null),
                        _foot(l, on: on, ramadan: ramadan != null),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sky(
    AppLocalizations l, {
    required String title,
    required DateTime now,
    required DateTime at,
    required SkyTones tones,
    required SkyHours hours,
    required ({DateTime suhoorEnds, DateTime iftar}) times,
    required DateTime next,
    required bool fastDay,
    required bool fastNext,
    required DateTime earliest,
  }) {
    final ink = tones[5];
    final before = at.isBefore(times.iftar);
    final home = fastDay && at.difference(times.iftar).inSeconds.abs() < 60;
    final left = before ? times.iftar.difference(at) : next.difference(at);
    final minutes = max(0, (left.inSeconds / 60).ceil());
    final note = home
        ? l.iftarNow(clockTime(times.iftar))
        : before
        ? (fastDay ? l.toIftarAt : l.toSunsetAt)(clockTime(times.iftar))
        : (fastNext ? l.toFastAt : l.toFajrAt)(clockTime(next));
    final looking = (at.difference(now).inMinutes).abs() >= 8;

    void look(DateTime to) {
      if (to.isBefore(earliest)) to = earliest;
      final last = next.subtract(const Duration(minutes: 1));
      if (to.isAfter(last)) to = last;
      // The moment itself is easy to find.
      if (to.difference(times.iftar).inMinutes.abs() < 8) to = times.iftar;
      if (before && !to.isBefore(times.iftar) && fastDay) {
        HapticFeedback.mediumImpact();
        _pet.act(PetAct.eat, item: 'dates');
      }
      _back.stop();
      _away.value = to.difference(now);
    }

    return LayoutBuilder(
      builder: (context, box) {
        final k = box.maxWidth / 390;
        final rtl = l.isArabic;
        final sun = SkyPainter.sunAt(
          hours,
          hours.dawn + at.difference(times.suhoorEnds).inSeconds / 3600,
        );
        _pet.look(before ? sun : null);
        Widget end(String time, String name, CrossAxisAlignment side) =>
            DefaultTextStyle.merge(
              style: const TextStyle(color: Color(0xFFFFE4EE)),
              child: Column(
                crossAxisAlignment: side,
                children: [
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 32,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(name, style: const TextStyle(fontSize: 19)),
                ],
              ),
            );
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: SizedBox(
            height: _height * k,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    slider: true,
                    label: l.lookThroughDay,
                    value: '${clockTime(at)}. $note',
                    increasedValue: clockTime(
                      at.add(const Duration(minutes: 30)),
                    ),
                    decreasedValue: clockTime(
                      at.subtract(const Duration(minutes: 30)),
                    ),
                    onIncrease: () => look(at.add(const Duration(minutes: 30))),
                    onDecrease: () =>
                        look(at.subtract(const Duration(minutes: 30))),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _pet.act(PetAct.nod),
                      onHorizontalDragUpdate: (d) => look(
                        // Read again: several moves can come in one frame.
                        now
                            .add(_away.value)
                            .add(
                              Duration(
                                seconds: ((rtl ? -1 : 1) * d.delta.dx / k * 145)
                                    .round(),
                              ),
                            ),
                      ),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: SkyPainter(
                            hours,
                            hours.dawn +
                                at.difference(times.suhoorEnds).inSeconds /
                                    3600,
                            tones,
                            mirror: rtl,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: FittedBox(
                      alignment: Alignment.topCenter,
                      fit: BoxFit.fitWidth,
                      child: SizedBox(
                        width: 390,
                        height: _height,
                        child: PetView(_pet),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 8,
                  end: 8,
                  top: 4,
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: ink),
                    child: Row(
                      children: [
                        TopIcon(
                          'back',
                          MaterialLocalizations.of(context).backButtonTooltip,
                          () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 4),
                        TopTitle(title),
                        TopIcon(
                          'settings',
                          l.settings,
                          () => open(context, const FastingSettingsScreen()),
                        ),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 22,
                  end: 22,
                  top: 58,
                  height: max(0, 186 * k - 58),
                  child: IgnorePointer(
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: ink),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.topStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (home)
                              Text(
                                l.iftar,
                                style: TextStyle(
                                  fontSize: 92,
                                  height: rtl ? 1.1 : 0.95,
                                  letterSpacing: rtl ? 0 : -3.6,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            else
                              BigTime(minutes, size: rtl ? 88 : 100),
                            const SizedBox(height: 6),
                            Text(
                              note,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 22,
                  end: 22,
                  top: (SkyPainter.ground + 20) * k,
                  child: Row(
                    children: [
                      end(
                        clockTime(times.suhoorEnds),
                        l.fajr,
                        CrossAxisAlignment.start,
                      ),
                      Expanded(
                        child: AnimatedOpacity(
                          opacity: looking ? 1 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: IgnorePointer(
                            ignoring: !looking,
                            child: ExcludeSemantics(
                              excluding: !looking,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Center(
                                  child: BigButton(
                                    // Narrow phones and large words have room
                                    // for one.
                                    k < 0.9 ||
                                            MediaQuery.textScalerOf(
                                                  context,
                                                ).scale(1) >
                                                1.1
                                        ? l.now
                                        : l.backToNow,
                                    small: true,
                                    quiet: true,
                                    color: World.calm.light,
                                    ink: World.calm.ink,
                                    onPressed: _toNow,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      end(
                        clockTime(times.iftar),
                        fastDay ? l.iftar : l.maghrib,
                        CrossAxisAlignment.end,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _foot(AppLocalizations l, {required bool on, required bool ramadan}) =>
      Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          22,
          16,
          max(20, MediaQuery.viewPaddingOf(context).bottom),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BigButton(
              on ? l.imNotFasting : l.imFasting,
              quiet: true,
              onPressed: () => _setFasting(!on),
            ),
            if (ramadan)
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                child: Text(
                  on ? l.noReasonNeeded : l.oneToMakeUp,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
          ],
        ),
      );
}

/// Water and food between iftar and suhoor, spread so that it is never a lot
/// at once.
class _Night extends StatelessWidget {
  final DateTime iftar, next;
  final bool ramadan;

  /// False while the fast lasts.
  final bool open;

  const _Night({
    required this.iftar,
    required this.next,
    required this.ramadan,
    required this.open,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final goal = water.dailyGoalMl;
    final cup = max(10, (goal / 80).round() * 10);
    final cups = water.totalMl / cup;
    // Shorter nights bring the cups closer together.
    final night = next.difference(iftar).inMinutes;
    final times = <int>[
      0,
      min(105, (night * 0.16).round()),
      min(210, (night * 0.32).round()),
      night - min(60, (night * 0.1).round()),
    ];
    final names = l.cupTimes(ramadan: ramadan);
    Future<void> drink() async {
      final known = {for (final e in water.entries) e.id};
      HapticFeedback.lightImpact();
      Sounds.play(Sound.water);
      await water.addWater(cup);
      if (!context.mounted) return;
      final added = [
        for (final e in water.entries)
          if (!known.contains(e.id)) e.id,
      ];
      showMessage(
        context,
        l.waterLogged(cup),
        onUndo: () => added.forEach(water.removeEntry),
      );
    }

    return Container(
      color: World.wine.deep,
      padding: const EdgeInsets.fromLTRB(16, 26, 16, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l.eightCups,
              style: const TextStyle(
                fontSize: 38,
                height: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
            child: Text(
              l.littleAtATime('${formatNumber(goal)} ${l.ml}'),
              style: const TextStyle(fontSize: 19),
            ),
          ),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, name) in names.indexed) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: Pressable(
                        label:
                            '$name, '
                            '${clockTime(iftar.add(Duration(minutes: times[i])))}. '
                            '${l.addMl(cup)}',
                        onTap: open ? drink : null,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(4, 14, 4, 12),
                          decoration: BoxDecoration(
                            color: World.wine.light,
                            borderRadius: BorderRadiusDirectional.horizontal(
                              start: Radius.circular(i == 0 ? 26 : 8),
                              end: Radius.circular(i == 3 ? 26 : 8),
                            ),
                          ),
                          child: Column(
                            children: [
                              FittedBox(
                                child: Row(
                                  children: [
                                    for (final n in [i * 2, i * 2 + 1])
                                      ObjectArt(
                                        'glass',
                                        size: 46,
                                        level:
                                            0.02 +
                                            0.7 * (cups - n).clamp(0.0, 1.0),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    name.replaceAll(' ', '\n'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      height: 1.15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                clockTime(
                                  iftar.add(Duration(minutes: times[i])),
                                ),
                                style: const TextStyle(fontSize: 17),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!open)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
              child: Text(
                l.cupsOpenAt(clockTime(iftar)),
                style: const TextStyle(fontSize: 18),
              ),
            ),
          const SizedBox(height: 16),
          InWorld(
            World.food,
            paint: false,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _meal(
                    context,
                    'iftar',
                    'dates',
                    l.iftar,
                    clockTime(iftar),
                    first: true,
                  ),
                  const SizedBox(width: 3),
                  _meal(
                    context,
                    'suhoor',
                    'yoghurt',
                    l.suhoor,
                    l.beforeTime(clockTime(next)),
                    first: false,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _meal(
    BuildContext context,
    String meal,
    String art,
    String name,
    String when, {
    required bool first,
  }) => Expanded(
    child: Pressable(
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => AddFoodScreen(meal: meal)),
      ),
      radius: 26,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        decoration: BoxDecoration(
          color: World.food.field,
          borderRadius: BorderRadiusDirectional.horizontal(
            start: Radius.circular(first ? 26 : 8),
            end: Radius.circular(first ? 8 : 26),
          ),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: World.food.ink),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ObjectArt(art, size: 82),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(when, style: const TextStyle(fontSize: 17)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Habits that fit the month. Objects only: prayer and Quran never share the
/// picture with the pet.
class _Deeds extends StatelessWidget {
  final bool ramadan;

  const _Deeds({required this.ramadan});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    final today = provider.today;
    Habit? named(String name) => [
      for (final h in provider.habits)
        if (h.name == name) h,
    ].firstOrNull;
    Future<void> add(String icon, String name) async {
      await provider.addHabit(name, icon: icon);
      final added = named(name);
      if (!context.mounted || added == null) return;
      showMessage(
        context,
        l.habitAdded(name),
        onUndo: () => provider.removeHabit(added.id),
      );
    }

    return InWorld(
      World.calm,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 26, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
              child: Text(
                ramadan ? l.forRamadan : l.forFastingDay,
                style: const TextStyle(
                  fontSize: 38,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Panel.rows(
              children: [
                for (final (icon, name) in l.ramadanHabits)
                  if (ramadan || icon != 'mosque')
                    switch (named(name)) {
                      null => ItemRow(
                        art: habitArt(icon, name),
                        title: name,
                        trailing: Semantics(
                          label: l.newHabit,
                          child: const AppIcon('plus', size: 26),
                        ),
                        onTap: () => add(icon, name),
                      ),
                      final habit => _row(context, provider, habit, today),
                    },
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    HabitProvider provider,
    Habit habit,
    DateTime today,
  ) {
    final done = provider.isHabitCompletedOnDate(habit.id, today);
    return MergeSemantics(
      child: Semantics(
        checked: done,
        child: ItemRow(
          art: habitArt(habit.icon, habit.name),
          title: habit.name,
          trailing: Container(
            width: 54,
            height: 46,
            decoration: BoxDecoration(
              color: done ? World.calm.ink : null,
              border: done ? null : Border.all(color: World.calm.ink, width: 3),
              borderRadius: BorderRadius.circular(18),
            ),
            child: done
                ? Center(
                    child: AppIcon('check', size: 26, color: World.calm.field),
                  )
                : null,
          ),
          onTap: () => logHabit(context, habit, today, done ? 0 : habit.target),
        ),
      ),
    );
  }
}
