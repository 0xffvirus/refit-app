import 'dart:math';
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/pet_service.dart';
import '../../services/usage.dart';
import '../../utils/dates.dart';
import '../../utils/food_art.dart';
import '../../utils/habit_icons.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../food/add_food_screen.dart';
import '../habit_tracker/habit_editor_screen.dart';
import '../habit_tracker/habit_grid_screen.dart' show logHabit;
import '../habit_tracker/mood_sleep_screen.dart';
import '../recipes/recipe_bits.dart';
import '../settings/pet_screen.dart';
import '../workout/live_screen.dart' show openWorkout;
import '../workout/workout_bits.dart';
import 'burrow.dart';

/// His home under the dune. Every room holds something you did, and he runs
/// there through the tunnel when it is opened.
class PlaceScreen extends StatefulWidget {
  /// Off when it was opened from his settings.
  final bool settings;
  final DateTime Function() clock;

  const PlaceScreen({
    super.key,
    this.settings = true,
    this.clock = DateTime.now,
  });

  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

/// Which spot of the scene stands where on the screen, and how large.
typedef _View = ({Offset spot, Offset at, double scale});

class _PlaceScreenState extends State<PlaceScreen>
    with TickerProviderStateMixin {
  static const _scale = 0.37;

  late final _wave = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    value: 1,
  );

  /// From the view before to the one of [_open].
  late final _camera = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  late final _run = AnimationController(vsync: this)..addListener(_ran);

  late Room _here = switch (widget.clock().hour) {
    >= 22 || < 5 => Room.sleep,
    _ => Room.books,
  };
  late final _pet = Pet(
    x: _here.stand,
    y: _here.feet,
    scale: _scale,
    shadow: false,
    instead: null,
  );

  Room? _open;

  /// The room that is fading out while the camera leaves it.
  Room? _shown;
  _View? _from, _now;
  List<Offset> _way = const [];
  Belongings? _had;
  Room? _fresh;

  bool get _calm => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    Usage.instance.count(Used.place);
    _settle();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_calm) {
      _wave.stop();
      _camera.value = 1;
    } else {
      if (!_wave.isAnimating) _wave.repeat();
      // It opens on him and pulls back to the whole home.
      if (_from == null) _camera.forward();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    _fall.dispose();
    _camera.dispose();
    _run.dispose();
    _pet.dispose();
    super.dispose();
  }

  // ── Him ──

  void _settle() => _pet.be(switch (_here) {
    Room.books => Habitually.read,
    Room.sleep => Habitually.sleep,
    Room.kitchen || Room.outside => Habitually.sit,
    _ => Habitually.idle,
  });

  /// Runs to [room] and does there what it is for.
  Future<void> _goTo(Room room) async {
    if (room == Room.worship || !_pet.here) return;
    if (room != _here) {
      _way = tunnel(_here, room);
      _here = room;
      if (!_calm) {
        var length = 0.0;
        for (var i = 1; i < _way.length; i++) {
          length += (_way[i] - _way[i - 1]).distance;
        }
        _pet.be(Habitually.run);
        _run.duration = Duration(
          milliseconds: (length * 2.1).clamp(380, 900).round(),
        );
        // Left for another room on the way: that run takes over.
        await _run.forward(from: 0).orCancel.catchError((_) {});
        if (!mounted || _here != room) return;
      }
      _pet
        ..x = room.stand
        ..y = room.feet
        ..scale = _scale
        ..flip = room == Room.gym;
    }
    _settle();
    final foods = _had?.foods ?? const [];
    switch (room) {
      case Room.gym:
        _pet.act(PetAct.gym);
      case Room.water:
        _pet.act(PetAct.drink, item: 'small');
      case Room.kitchen when foods.isNotEmpty:
        _pet.act(PetAct.eat, item: foods.last);
      case Room.outside:
        _pet.act(PetAct.stretch);
      case _:
    }
  }

  /// Along the tunnel he is smaller, as it is low.
  void _ran() {
    final lengths = [
      for (var i = 1; i < _way.length; i++) (_way[i] - _way[i - 1]).distance,
    ];
    final all = lengths.fold(0.0, (a, b) => a + b);
    final gone = Curves.easeInOut.transform(_run.value) * all;
    var i = 0, left = gone;
    while (i < lengths.length - 1 && left > lengths[i]) {
      left -= lengths[i++];
    }
    final a = _way[i], b = _way[i + 1];
    final p = Offset.lerp(a, b, lengths[i] == 0 ? 1 : left / lengths[i])!;
    final edge = min(gone, all - gone);
    _pet
      ..x = p.dx
      ..y = p.dy + 6
      ..scale = lerpDouble(_scale, 0.15, (edge / 50).clamp(0, 1))!;
    if ((b.dx - a.dx).abs() > 4) _pet.flip = b.dx < a.dx;
  }

  // ── The camera ──

  void _look(Room? room) {
    setState(() {
      _from = _now;
      _shown = room ?? _open;
      _open = room;
    });
    _calm ? _camera.value = 1 : _camera.forward(from: 0);
    if (room != null) _goTo(room);
  }

  void _step(int by) {
    final rooms = [
      for (final r in Room.values)
        if (r != Room.worship || _had?.lamp != null) r,
    ];
    HapticFeedback.selectionClick();
    _look(rooms[(rooms.indexOf(_open!) + by) % rooms.length]);
  }

  _View _viewOf(Room? room, Size size, EdgeInsets safe, bool arabic) {
    if (room == null) {
      final top = safe.top + 54, bottom = max(safe.bottom, 16.0);
      // From the sun to the floor of the lowest room.
      const first = 112.0, last = 766.0;
      final free = size.height - top - bottom;
      return (
        spot: Offset(burrowSize.width / 2, (first + last) / 2),
        at: Offset(size.width / 2, top + free / 2),
        scale: min(size.width / burrowSize.width, free / (last - first)),
      );
    }
    final free = size.height * 0.56 - safe.top;
    final c = room.box.center;
    return (
      spot: Offset(arabic ? burrowSize.width - c.dx : c.dx, c.dy),
      at: Offset(size.width / 2, safe.top + 8 + free / 2),
      scale: min(
        (size.width - 24) / room.box.width,
        (free - 16) / room.box.height,
      ),
    );
  }

  // ── What the rooms are about ──

  /// The habits whose drawing is one of [arts], the ones put away as well.
  List<Habit> _habits(HabitProvider p, Set<String> arts) => [
    for (final h in [...p.habits, ...p.archivedHabits])
      if (!isPrayer(h.icon, h.name) && arts.contains(habitArt(h.icon, h.name)))
        h,
  ];

  static const _arts = {
    Room.outside: {'shoes'},
    Room.books: {'book', 'bookOpen'},
    Room.gym: {'dumbbell'},
  };

  Belongings _belongings(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final workouts = context.watch<WorkoutProvider>().workouts;
    final food = context.watch<FoodProvider>();
    Set<String> days(Room room) => {
      for (final h in _habits(habits, _arts[room]!)) ...habits.doneDates(h.id),
    };
    final prayers = _prayers(habits);
    return Belongings(
      stones: days(Room.outside).length,
      books: days(Room.books).length,
      visits: {
        ...days(Room.gym),
        for (final w in workouts)
          if (w.finishedAt != null) dateKey(w.date),
        for (final w in context.watch<FitnessProvider>().healthWorkouts)
          dateKey(w.startedAt),
      }.length,
      days: {for (final h in habits.habits) ...habits.doneDates(h.id)}.length,
      foods: [
        if (isSameDay(food.date, food.today))
          for (final e in food.entries.skip(max(0, food.entries.length - 5)))
            foodArt(e.name),
      ],
      lamp: prayers.isEmpty
          ? null
          : prayers.every((h) => !habits.isLeftOn(h, habits.today)),
    );
  }

  /// The prayer habits of today, or all of them on a day without one.
  List<Habit> _prayers(HabitProvider p) {
    List<Habit> of(List<Habit> habits) => [
      for (final h in habits)
        if (isPrayer(h.icon, h.name)) h,
    ];
    final today = of(p.habitsFor(p.today));
    return today.isEmpty ? of(p.habits) : today;
  }

  /// Something new in a room falls into place.
  void _notice(Belongings has) {
    final had = _had;
    _had = has;
    if (had == null) return;
    for (final r in const [Room.outside, Room.books, Room.gym, Room.kitchen]) {
      if (has.of(r) > had.of(r)) {
        _fresh = r;
        if (!_calm) _fall.forward(from: 0);
      }
    }
  }

  ({String title, String line, String? go, VoidCallback? onGo}) _about(
    BuildContext context,
    Room room,
    Belongings has,
  ) {
    final l = AppLocalizations.of(context);
    final habits = context.watch<HabitProvider>();
    final pet = context.watch<PetService>().mode != PetMode.off;
    final today = habits.today;
    ({String title, String line, String? go, VoidCallback? onGo}) habitRoom() {
      final mine = [
        for (final h in _habits(habits, _arts[room]!))
          if (!h.archived) h,
      ];
      final left = mine
          .where((h) => !habits.isHabitCompletedOnDate(h.id, today))
          .firstOrNull;
      return (
        title: l.roomCount(room.name, has.of(room)),
        line: l.roomLine(room.name, pet: pet),
        go: mine.isEmpty
            ? l.newHabit
            : left == null
            ? null
            : l.yesDone,
        onGo: mine.isEmpty
            ? () => open(context, const HabitEditorScreen())
            : () => _log(left!),
      );
    }

    switch (room) {
      case Room.outside || Room.books:
        return habitRoom();
      case Room.gym:
        return (
          title: l.roomCount(room.name, has.visits),
          line: l.roomLine(room.name, pet: pet),
          go: l.startAWorkout,
          onGo: () => openWorkout(context),
        );
      case Room.water:
        final water = context.watch<WaterProvider>();
        return (
          title: '${formatNumber(water.totalMl)} ${l.ml}',
          line: l.roomLine(room.name, pet: pet),
          go: '+ ${l.mlAmount(330)}',
          onGo: () => _drink(water),
        );
      case Room.kitchen:
        final food = context.watch<FoodProvider>();
        final entries = isSameDay(food.date, food.today)
            ? food.entries
            : const <Never>[];
        return (
          title: l.roomCount(room.name, entries.length),
          line: entries.isEmpty
              ? l.roomLine(room.name, pet: pet)
              : l.lastEaten(entries.last.name, pet: pet),
          go: l.addFood,
          onGo: () => open(context, const AddFoodScreen()),
        );
      case Room.sleep:
        final hours = habits.getDailyLogForDate(today)?.sleepHours;
        return (
          title: hours == null
              ? l.roomName(room.name)
              : l.duration(Duration(minutes: (hours * 60).round())),
          line: hours == null
              ? l.roomLine(room.name, pet: pet)
              : l.sleptToo(pet: pet),
          go: l.moodAndSleep,
          onGo: () => open(context, MoodSleepScreen(selectedDate: today)),
        );
      case Room.worship:
        final prayers = _prayers(habits);
        final left = prayers
            .where((h) => habits.isLeftOn(h, today))
            .firstOrNull;
        return (
          title: (left ?? prayers.firstOrNull)?.name ?? '',
          line: l.lampLine(lit: left == null),
          go: left == null ? null : l.yesDone,
          onGo: left == null ? null : () => _log(left),
        );
    }
  }

  Future<void> _log(Habit habit) async {
    if (!isPrayer(habit.icon, habit.name)) _pet.act(PetAct.nod);
    await logHabit(
      context,
      habit,
      context.read<HabitProvider>().today,
      habit.target,
    );
  }

  Future<void> _drink(WaterProvider water) async {
    final l = AppLocalizations.of(context);
    HapticFeedback.lightImpact();
    _pet.act(PetAct.drink, item: 'small');
    final entry = await water.addWater(330);
    if (!mounted) return;
    showMessage(
      context,
      l.waterLogged(330),
      onUndo: () => water.removeEntry(entry.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final has = _belongings(context);
    _notice(has);
    final pet = context.watch<PetService>();
    final water = context.watch<WaterProvider>();
    final safe = MediaQuery.viewPaddingOf(context);
    final open = _open;
    // Underground the clock stands on the dark earth.
    final dark = open != null && open.box.top > 400;
    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _look(null);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: denColors(pet.den).earth,
          bottomNavigationBar: AnimatedSize(
            duration: Duration(milliseconds: _calm ? 0 : 320),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open == null
                ? const SizedBox(width: double.infinity)
                : _Panel(
                    key: ValueKey(open),
                    world: open.world,
                    about: _about(context, open, has),
                    onOut: () => _look(null),
                    onNext: () => _step(1),
                  ),
          ),
          extendBody: true,
          body: InWorld(
            World.calm,
            paint: false,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: open != null && open == _here
                        ? () => _pet.act(PetAct.poke)
                        : null,
                    onHorizontalDragEnd: open == null
                        ? null
                        : (d) {
                            final v = d.primaryVelocity ?? 0;
                            if (v.abs() < 200) return;
                            _step(v < 0 == !l.isArabic ? 1 : -1);
                          },
                    child: LayoutBuilder(
                      builder: (context, box) =>
                          _scene(l, has, water.percentage, box.biggest, safe),
                    ),
                  ),
                ),
                if (open == null)
                  PositionedDirectional(
                    start: 8,
                    end: 8,
                    top: safe.top + 4,
                    child: Row(
                      children: [
                        TopIcon(
                          'back',
                          MaterialLocalizations.of(context).backButtonTooltip,
                          () => Navigator.maybePop(context),
                        ),
                        const SizedBox(width: 4),
                        TopTitle(
                          l.placeOf(
                            pet.mode == PetMode.off ? null : petName(context),
                          ),
                        ),
                        if (widget.settings)
                          TopIcon('settings', l.thePet, () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const PetScreen(place: false),
                              ),
                            );
                          }),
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

  Widget _scene(
    AppLocalizations l,
    Belongings has,
    double water,
    Size size,
    EdgeInsets safe,
  ) {
    final to = _viewOf(_open, size, safe, l.isArabic);
    final from = _from ?? _viewOf(_here, size, safe, l.isArabic);
    return AnimatedBuilder(
      animation: _camera,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_camera.value);
        final view = _now = (
          spot: Offset.lerp(from.spot, to.spot, t)!,
          at: Offset.lerp(from.at, to.at, t)!,
          scale: lerpDouble(from.scale, to.scale, t)!,
        );
        final faded = _open == null ? 1 - t : 1.0;
        final shown = _camera.isCompleted ? _open : _shown;
        final poolFades =
            shown != null && shown != Room.water && shown != Room.outside;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: burrowSize.width,
            maxWidth: burrowSize.width,
            minHeight: burrowSize.height,
            maxHeight: burrowSize.height,
            child: Transform(
              transform: Matrix4.identity()
                ..translateByDouble(
                  view.at.dx - view.spot.dx * view.scale,
                  view.at.dy - view.spot.dy * view.scale,
                  0,
                  1,
                )
                ..scaleByDouble(view.scale, view.scale, 1, 1),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: BurrowPainter(
                          has,
                          open: shown,
                          faded: faded,
                          fresh: _fresh,
                          fall: _fall,
                          mirror: l.isArabic,
                          den: context.watch<PetService>().den,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(child: IgnorePointer(child: PetView(_pet))),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: TweenAnimationBuilder(
                        tween: Tween(end: water),
                        duration: Duration(milliseconds: _calm ? 0 : 700),
                        curve: Curves.easeOutBack,
                        builder: (context, level, _) => CustomPaint(
                          painter: PoolPainter(
                            level,
                            _wave,
                            opacity: poolFades ? 1 - 0.9 * faded : 1,
                            mirror: l.isArabic,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_open == null)
                    for (final r in Room.values)
                      if (r != Room.worship || has.lamp != null)
                        _door(l, r, has),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _door(AppLocalizations l, Room room, Belongings has) {
    final name = l.roomName(room.name);
    return PositionedDirectional(
      start: room.box.left,
      top: room.box.top,
      width: room.box.width,
      height: room.box.height,
      child: Pressable(
        label: switch (room) {
          Room.outside ||
          Room.books ||
          Room.gym ||
          Room.kitchen => '$name, ${l.roomCount(room.name, has.of(room))}',
          _ => name,
        },
        radius: 34,
        scale: 0.99,
        onTap: () {
          HapticFeedback.selectionClick();
          _look(room);
        },
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: 14,
            top: l.isArabic ? 5 : 9,
            end: 10,
          ),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: Text(
              name,
              maxLines: 1,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.25),
              style: TextStyle(
                fontSize: 17,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: room.world.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the open room is about, and one thing to do there.
class _Panel extends StatelessWidget {
  final World world;
  final ({String title, String line, String? go, VoidCallback? onGo}) about;
  final VoidCallback onOut, onNext;

  const _Panel({
    super.key,
    required this.world,
    required this.about,
    required this.onOut,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
      child: InWorld(
        world,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 110,
                maxHeight: max(110, size.height * 0.28),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 10),
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        about.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textScaler: TextScaler.noScaling,
                        style: askStyle(l, 44),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        about.line,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                        style: const TextStyle(fontSize: 20, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Foot(world, [
              Pressable(
                label: l.wholeHome,
                radius: 28,
                onTap: onOut,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: world.deep,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Center(child: AppIcon('back', size: 30)),
                ),
              ),
              Expanded(
                child: about.go == null
                    ? BigButton(l.nextRoom, onPressed: onNext)
                    : BigButton(about.go!, onPressed: about.onGo),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
