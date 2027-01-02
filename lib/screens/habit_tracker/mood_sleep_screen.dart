import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../art/mood_faces.dart';
import '../../l10n/app_localizations.dart';
import '../../models/daily_log.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/habit_provider.dart';
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

/// Logs a mood and says so, with the way back.
Future<void> logMood(BuildContext context, DateTime date, int mood) async {
  final l = AppLocalizations.of(context);
  Sounds.play(Sound.pop);
  final undo = await context.read<HabitProvider>().saveDailyLog(
    date: date,
    mood: mood,
  );
  if (!context.mounted) return;
  showMessage(context, l.moodLogged(l.moodLabels[mood]), onUndo: undo);
}

/// When the night of [log] began and ended. A night that only has its hours is
/// taken to end at seven.
(int, int) nightOf(DailyLog log) =>
    (log.bed ?? 420 - (log.sleepHours * 60).round(), log.wake ?? 420);

/// One night between its moon and its sun, the mood of the day after it, and
/// the week of both.
class MoodSleepScreen extends StatefulWidget {
  final DateTime selectedDate;

  const MoodSleepScreen({super.key, required this.selectedDate});

  @override
  State<MoodSleepScreen> createState() => _MoodSleepScreenState();
}

class _MoodSleepScreenState extends State<MoodSleepScreen>
    with SingleTickerProviderStateMixin {
  /// How tall the night is, and where its ground starts.
  static const _height = 400.0, _ground = 354.0, _top = 136.0;

  late DateTime _date = widget.selectedDate;

  /// While a finger moves it. Otherwise the night is the one that is saved.
  (int, int)? _night;
  double _moved = 0;
  (int, int) _start = (0, 0);

  final _pet = Pet(
    x: 195,
    y: 378,
    scale: 0.66,
    instead: 'bed',
    insteadSize: 0.86,
    shadow: false,
  )..be(Habitually.sleep, item: 'bed');

  /// The minutes in the middle of the screen, and how many fit on it.
  double? _middle;
  double _span = 1080;
  double _fromMiddle = 0, _toMiddle = 0, _fromSpan = 0, _toSpan = 0;
  late final AnimationController _settle =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 420),
      )..addListener(() {
        final k = Curves.easeOutCubic.transform(_settle.value);
        setState(() {
          _middle = _fromMiddle + (_toMiddle - _fromMiddle) * k;
          _span = _fromSpan + (_toSpan - _fromSpan) * k;
        });
      });

  @override
  void dispose() {
    _settle.dispose();
    _pet.dispose();
    super.dispose();
  }

  static double _spanOf((int, int) night) =>
      max(1080, (night.$2 - night.$1) * 2.06);

  /// Brings the night back to the middle.
  void _centre((int, int) night) {
    _fromMiddle = _middle ?? 0;
    _fromSpan = _span;
    _toMiddle = (night.$1 + night.$2) / 2;
    _toSpan = _spanOf(night);
    MediaQuery.disableAnimationsOf(context)
        ? _settle.value = 1
        : _settle.forward(from: 0);
  }

  /// What is shown when nothing is logged: the last night that was.
  (int, int) _usual(HabitProvider habits) {
    final before = [
      for (final log in habits.allLogs.values)
        if (log.sleepHours > 0 && log.date.isBefore(_date)) log,
    ]..sort((a, b) => a.date.compareTo(b.date));
    return before.isEmpty ? (-60, 420) : nightOf(before.last);
  }

  Future<void> _save((int, int) night) async {
    final l = AppLocalizations.of(context);
    final undo = await context.read<HabitProvider>().saveDailyLog(
      date: _date,
      night: night,
    );
    if (!mounted) return;
    setState(() => _night = null);
    _centre(night);
    showMessage(
      context,
      l.sleepLogged(l.duration(Duration(minutes: night.$2 - night.$1))),
      onUndo: () async {
        await undo();
        if (!mounted) return;
        final habits = context.read<HabitProvider>();
        final log = habits.getDailyLogForDate(_date);
        _centre(
          log == null || log.sleepHours == 0 ? _usual(habits) : nightOf(log),
        );
      },
    );
  }

  /// Moves one end, or the whole night, by [minutes] in steps of ten.
  (int, int) _shift((int, int) night, int end, double minutes) {
    int ten(double v) => (v / 10).round() * 10;
    final (bed, wake) = night;
    return switch (end) {
      -1 => (ten(bed + minutes).clamp(wake - 780, wake - 60), wake),
      1 => (bed, ten(wake + minutes).clamp(bed + 60, bed + 780)),
      _ => (ten(bed + minutes), ten(bed + minutes) + wake - bed),
    };
  }

  void _pick(DateTime date) {
    HapticFeedback.selectionClick();
    setState(() {
      _date = date;
      _night = null;
      _middle = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final habits = context.watch<HabitProvider>();
    final log = habits.getDailyLogForDate(_date);
    final logged = log != null && log.sleepHours > 0;
    final saved = logged ? nightOf(log) : _usual(habits);
    final night = _night ?? saved;
    if (_middle == null) {
      _middle = (night.$1 + night.$2) / 2;
      _span = _spanOf(night);
    }
    final today = isSameDay(_date, habits.today);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: World.calm.field,
        body: InWorld(
          World.night,
          paint: false,
          child: Column(
            children: [
              Container(
                color: World.night.field,
                padding: EdgeInsets.fromLTRB(
                  8,
                  MediaQuery.viewPaddingOf(context).top,
                  16,
                  0,
                ),
                child: Row(
                  children: [
                    TopIcon(
                      'back',
                      MaterialLocalizations.of(context).backButtonTooltip,
                      () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    TopTitle(today ? l.lastNight : l.shortDate(_date)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _scene(
                      l,
                      saved: saved,
                      night: night,
                      // Slept time can be less than the time in bed.
                      minutes: _night == null && logged
                          ? (log.sleepHours * 60).round()
                          : night.$2 - night.$1,
                      sure: logged || _night != null,
                    ),
                    _how(l, log, logged, night),
                    _mood(l, log?.mood ?? 0, today: today),
                    _week(l, habits),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scene(
    AppLocalizations l, {
    required (int, int) saved,
    required (int, int) night,
    required int minutes,
    required bool sure,
  }) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.15,
    child: LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final k = w / _span;
        double at(int minute) => (minute - _middle!) * k + w / 2;
        final (left, right) = (at(night.$1), at(night.$2));
        final handle = min(100.0, w * 0.27);
        final way = l.isArabic ? -1 : 1;
        _pet
          ..x = (left + right) / 2
          ..scale = ((right - left) / 250).clamp(0.34, 0.66);

        Widget grip(int end, Widget child) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) {
            _settle.stop();
            _moved = 0;
            _start = night;
          },
          onHorizontalDragUpdate: (d) {
            _moved += way * d.delta.dx / k;
            final next = _shift(_start, end, _moved);
            if (next == (_night ?? saved)) return;
            HapticFeedback.selectionClick();
            setState(() {
              _night = next;
              // More hours come into view when an end reaches the edge.
              final far = max(_middle! - next.$1, next.$2 - _middle!);
              if (end != 0) {
                _span = max(_span, far * w / (w / 2 - handle * 0.9));
              }
            });
          },
          onHorizontalDragCancel: () => setState(() => _night = null),
          onHorizontalDragEnd: (_) => switch (_night) {
            null => null,
            final night => _save(night),
          },
          child: child,
        );

        Widget edge(int end) {
          final minute = end < 0 ? night.$1 : night.$2;
          final world = end < 0 ? World.wine : World.food;
          String time(int m) => clockTime(_date.add(Duration(minutes: m)));
          final (more, less) = (
            _shift(night, end, 10),
            _shift(night, end, -10),
          );
          return Semantics(
            slider: true,
            label: end < 0 ? l.asleep : l.awake,
            value: time(minute),
            increasedValue: time(end < 0 ? more.$1 : more.$2),
            decreasedValue: time(end < 0 ? less.$1 : less.$2),
            onIncrease: () => _save(more),
            onDecrease: () => _save(less),
            excludeSemantics: true,
            child: grip(
              end,
              Container(
                alignment: end < 0
                    ? AlignmentDirectional.topEnd
                    : AlignmentDirectional.topStart,
                decoration: BoxDecoration(
                  color: world.field,
                  borderRadius: BorderRadiusDirectional.only(
                    topStart: Radius.circular(end < 0 ? 0 : 44),
                    topEnd: Radius.circular(end < 0 ? 44 : 0),
                  ),
                ),
                child: SizedBox(
                  width: handle,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 20, 8, 0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DefaultTextStyle.merge(
                        style: TextStyle(color: world.ink),
                        child: Column(
                          children: [
                            Text(
                              time(minute),
                              style: const TextStyle(
                                fontSize: 31,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ObjectArt(end < 0 ? 'moon' : 'sun', size: 62),
                            const SizedBox(height: 4),
                            Text(
                              end < 0 ? l.asleep : l.awake,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Container(
          height: _height,
          color: World.night.field,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              const Positioned.fill(child: CustomPaint(painter: _Stars())),
              PositionedDirectional(
                start: 22,
                end: 22,
                top: 2,
                height: 104,
                child: AnimatedOpacity(
                  opacity: sure ? 1 : 0.5,
                  duration: const Duration(milliseconds: 200),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BigTime(minutes, size: l.isArabic ? 90 : 104),
                  ),
                ),
              ),
              PositionedDirectional(
                start: left,
                width: max(0, right - left),
                top: _top,
                bottom: 0,
                child: ExcludeSemantics(child: grip(0, const SizedBox())),
              ),
              PositionedDirectional(
                start: -w,
                width: max(0, left + w),
                top: _top,
                bottom: 0,
                child: edge(-1),
              ),
              PositionedDirectional(
                start: right,
                width: w * 2,
                top: _top,
                bottom: 0,
                child: edge(1),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _Ground(mirror: l.isArabic),
                    child: PetView(_pet),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _how(
    AppLocalizations l,
    DailyLog? log,
    bool logged,
    (int, int) night,
  ) => Container(
    color: World.night.deep,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: Text(
            logged ? l.howWasIt : l.moveTheNight,
            style: const TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (!logged)
          BigButton(l.sleptLikeThis, onPressed: () => _save(night))
        else
          Row(
            children: [
              for (final (i, name) in l.sleepQualities.indexed) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  child: Choice(
                    label: name,
                    selected: log!.sleepQuality == i + 1,
                    onTap: () => context.read<HabitProvider>().saveDailyLog(
                      date: _date,
                      // Again on the same one takes it away.
                      quality: log.sleepQuality == i + 1 ? 0 : i + 1,
                    ),
                  ),
                ),
              ],
            ],
          ),
      ],
    ),
  );

  Widget _mood(AppLocalizations l, int mood, {required bool today}) => InWorld(
    World.wine,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 26, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _Title(today ? l.andToday : l.andThatDay),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
            child: Semantics(
              liveRegion: true,
              child: Text(
                mood == 0 ? l.howeverItIs : l.moodLabels[mood],
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          MoodPicker(
            value: mood,
            onChanged: (m) {
              if (m != mood) logMood(context, _date, m);
            },
          ),
        ],
      ),
    ),
  );

  /// Each night hangs from the hour it began to the hour it ended, with the
  /// face of the day under it.
  Widget _week(AppLocalizations l, HabitProvider habits) {
    final sunday = sundayOf(_date);
    final logs = [
      for (var i = 0; i < 7; i++) habits.getDailyLogForDate(addDays(sunday, i)),
    ];
    final nights = [
      for (final log in logs)
        if (log != null && log.sleepHours > 0) log,
    ];
    final average = nights.isEmpty
        ? 0.0
        : nights.fold(0.0, (a, n) => a + n.sleepHours) / nights.length;
    final from = nights.map((n) => nightOf(n).$1).fold(-60, min) - 30;
    final to = nights.map((n) => nightOf(n).$2).fold(420, max) + 30;
    const tall = 196.0;
    return InWorld(
      World.calm,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          26,
          16,
          26 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _Title(
                nights.isEmpty
                    ? l.noNights
                    : l.aNight(
                        l.duration(Duration(minutes: (average * 60).round())),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
              child: Text(
                nights.isEmpty ? l.nightsShowHere : l.averageThisWeek,
                style: const TextStyle(fontSize: 20),
              ),
            ),
            MediaQuery.withNoTextScaling(
              child: Row(
                children: [
                  for (final (i, log) in logs.indexed) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: _day(
                        l,
                        addDays(sunday, i),
                        log,
                        from: from,
                        perMinute: tall / (to - from),
                        tall: tall,
                        ahead: addDays(sunday, i).isAfter(habits.today),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _day(
    AppLocalizations l,
    DateTime day,
    DailyLog? log, {
    required int from,
    required double perMinute,
    required double tall,
    required bool ahead,
  }) {
    const world = World.calm;
    final slept = log != null && log.sleepHours > 0;
    final on = isSameDay(day, _date);
    String time(int m) => clockTime(day.add(Duration(minutes: m)));
    return Pressable(
      label: [
        l.weekdays[day.weekday % 7],
        if (slept) l.duration(Duration(minutes: (log.sleepHours * 60).round())),
        if (slept && log.bed != null)
          '${time(nightOf(log).$1)} – ${time(nightOf(log).$2)}',
        if (log != null && log.mood > 0) l.moodLabels[log.mood],
      ].join(', '),
      selected: on,
      scale: 1,
      onTap: ahead || on ? null : () => _pick(day),
      child: Column(
        children: [
          Container(
            height: tall,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: world.deep,
              borderRadius: BorderRadius.circular(12),
            ),
            child: !slept
                ? null
                : Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: (nightOf(log).$1 - from) * perMinute,
                        height: (nightOf(log).$2 - nightOf(log).$1) * perMinute,
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            // Paler when its hours are only a guess.
                            color: log.bed == null ? world.deeper : world.ink,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatNumber(log.sleepHours, decimals: 1),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: log.bed == null
                                    ? world.ink
                                    : world.field,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          if (log != null && log.mood > 0)
            MoodFace(log.mood, size: 40)
          else
            Container(
              width: 30,
              height: 30,
              margin: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: world.deep,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(height: 6),
          SizedBox(
            height: 26,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                l.weekdaysShort[day.weekday % 7],
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  decoration: on ? TextDecoration.underline : null,
                  decorationThickness: 3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String text;

  const _Title(this.text);

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 40,
        height: 1.1,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _Stars extends CustomPainter {
  const _Stars();

  static final _random = Random(11);
  static final _places = [
    for (var i = 0; i < 24; i++) (_random.nextDouble(), _random.nextDouble()),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = World.calm.field;
    for (final (i, (x, y)) in _places.indexed) {
      canvas.drawCircle(
        Offset(x * size.width, 122 + y * 190),
        i % 5 == 0 ? 3.5 : 2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}

class _Ground extends CustomPainter {
  final bool mirror;

  const _Ground({required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    const y = _MoodSleepScreenState._ground;
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..cubicTo(w * 0.3, y - 22, w * 0.67, y + 22, w, y - 6)
        ..lineTo(w, size.height + 1)
        ..lineTo(0, size.height + 1)
        ..close(),
      Paint()..color = World.night.deep,
    );
  }

  @override
  bool shouldRepaint(_Ground old) => old.mirror != mirror;
}
