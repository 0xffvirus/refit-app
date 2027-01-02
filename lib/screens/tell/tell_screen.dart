import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/ears.dart';
import '../../services/fasting_service.dart';
import '../../services/plus_service.dart';
import '../../services/refit_ai.dart';
import '../../services/sounds.dart';
import '../../utils/dates.dart';
import '../../utils/exercises.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/day_bar.dart';
import '../../widgets/marked_text.dart';
import '../../widgets/ui.dart';
import '../food/add_food_screen.dart';
import '../habit_tracker/habit_grid_screen.dart';
import '../plus/ai_consent.dart';
import '../plus/plus_screen.dart';
import '../progress/week_screen.dart';
import '../recipes/recipe_bits.dart';
import '../water_tracker/water_tracking_screen.dart';
import '../workout/live_screen.dart';
import '../workout/workout_bits.dart';
import 'landing.dart';

enum _Stage { idle, hearing, thinking, shown }

/// A tile to choose instead of an answer.
typedef _Pick = ({
  World world,
  String? art,
  String? icon,
  String label,
  VoidCallback onTap,
});

/// Say what you did. The sentence fills the screen, the words that count turn
/// into colour, and each drops under his feet as the real thing.
class TellScreen extends StatefulWidget {
  final RefitAi? ai;

  const TellScreen({super.key, this.ai});

  @override
  State<TellScreen> createState() => _TellScreenState();
}

class _TellScreenState extends State<TellScreen>
    with SingleTickerProviderStateMixin {
  late final _ai = widget.ai ?? RefitAi();
  final _field = TextEditingController();
  final _focus = FocusNode();
  final _pet = Pet(
    x: 0,
    y: 226,
    scale: 0.74,
    flip: true,
    shadow: false,
    instead: 'phone',
  );

  /// Carries the thing from its words down into its block.
  late final _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  final _body = GlobalKey();
  ({Rect from, Rect to, String art})? _flying;

  _Stage _stage = _Stage.idle;
  String _words = '';
  Told _told = const Told();

  /// What was logged. Stays while he asks for the rest.
  List<Landed> _landed = [];
  final _arts = <Said, GlobalKey>{};

  /// What each mark in the sentence stands for.
  final _text = GlobalKey<MarkedTextState>();
  List<Said?> _marked = const [];
  final _takenBack = <Said>{};

  /// Whether the AI did something for them while this was open.
  bool _helped = false;

  String _say = '', _note = '';
  List<_Pick> _picks = const [];
  String _answer = 'none';

  /// Counts the sentences, so that an older one stops.
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    _pet.be(Habitually.idle);
    _field.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _turn++;
    if (_stage == _Stage.hearing) unawaited(Ears.instance.cancel());
    _field.dispose();
    _focus.dispose();
    _flight.dispose();
    _pet.dispose();
    super.dispose();
  }

  // ── Hear, think, do ──

  Future<void> _hear() async {
    final l = AppLocalizations.of(context);
    final turn = ++_turn;
    bool live() => _turn == turn;
    HapticFeedback.lightImpact();
    _focus.unfocus();
    _pet.be(Habitually.listen);
    setState(() {
      _clear();
      _stage = _Stage.hearing;
    });
    final able = await Ears.instance.listen(
      arabic: l.isArabic,
      onWords: (words) {
        if (!mounted || !live()) return;
        _pet.kick(Joint.eF, words.length.isEven ? 4 : -4);
        setState(() => _words = words);
      },
      onEnd: () {
        if (!mounted || !live()) return;
        _words.trim().isEmpty ? _rest() : _send(_words);
      },
    );
    if (able) {
      if (!mounted) await Ears.instance.cancel();
      return;
    }
    if (!mounted || !live()) return;
    _rest();
    showMessage(context, l.cantHear);
  }

  void _clear() {
    _words = _say = _note = '';
    _answer = 'none';
    _told = const Told();
    _landed = [];
    _picks = const [];
    _takenBack.clear();
  }

  void _rest([String say = '']) {
    _pet.be(Habitually.idle);
    setState(() {
      _clear();
      _say = say;
      _stage = _Stage.idle;
    });
  }

  /// [more] answers his question, and keeps what was logged before it.
  Future<void> _send(String text, {bool more = false}) async {
    text = text.trim();
    if (text.isEmpty || _stage == _Stage.thinking) return;
    final l = AppLocalizations.of(context);
    final turn = ++_turn;
    bool live() => _turn == turn;
    _focus.unfocus();
    if (!await agreedToSend(
      context,
      what: 'tell',
      explanation: l.aiConsentTellBody,
    )) {
      if (!mounted || !live()) return;
      _rest();
      _field.text = text;
      return;
    }
    if (!mounted || !live()) return;
    final before = more ? _landed : <Landed>[];
    _pet.be(Habitually.think);
    setState(() {
      _clear();
      _landed = before;
      _words = text;
      _say = l.oneMoment;
      _stage = _Stage.thinking;
      _field.clear();
    });
    try {
      final told = await _ai.understand(
        text,
        habits: {
          for (final h in context.read<HabitProvider>().habits)
            if (h.name.length <= 120) h.name,
        }.take(40).toList(),
        exercises: {
          ...exercises.keys,
          for (final name in context.read<WorkoutProvider>().recentExercises)
            if (name.length <= 60) name,
        }.take(80).toList(),
        arabic: l.isArabic,
      );
      if (mounted && live()) await _show(told, live);
    } on AiException catch (e) {
      if (mounted && live()) _stuck(e.problem);
    }
  }

  Future<void> _wait(int ms) => Future<void>.delayed(
    Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 40 : ms),
  );

  Future<void> _show(Told told, bool Function() live) async {
    final l = AppLocalizations.of(context);
    final landing = Landing(context);
    // Another day may still be open in the diary or on the water screen.
    final food = context.read<FoodProvider>();
    await context.read<WaterProvider>().setDate(
      FastingService.instance.dayOf(DateTime.now()),
    );
    await food.setDate(null);
    final landed = <Landed>[];
    var failed = false;
    for (final said in told.items) {
      try {
        if (await landing.log(said) case final done?) landed.add(done);
      } catch (e) {
        debugPrint('Not logged: $e');
        failed = true;
      }
    }
    if (!mounted || !live()) return;
    if (landed.isNotEmpty || told.answer != 'none') _helped = true;

    _pet.be(Habitually.idle);
    setState(() {
      _told = told;
      _say = '';
      _stage = _Stage.shown;
    });
    for (final done in landed) {
      setState(() => _landed = [..._landed, done]);
      HapticFeedback.lightImpact();
      if (done.act != null) {
        Sounds.play(Sound.pop);
        await _fly(done);
      }
      if (!mounted || !live()) return;
      if (done.act case final act?) {
        unawaited(
          _pet.act(
            act,
            item: act == PetAct.drink || act == PetAct.eat ? done.art : null,
          ),
        );
      }
      await _wait(
        done.act == PetAct.drink || done.act == PetAct.eat ? 900 : 600,
      );
      if (!mounted || !live()) return;
    }

    final count = landed.where((d) => d.undo != null).length;
    if (told.question case final question?) {
      _pet.be(Habitually.listen);
      final world = switch (landed.lastOrNull?.world) {
        World.done => World.water,
        _ => World.done,
      };
      setState(() {
        _say = question.text;
        _note = count > 0 ? l.thingsLogged(count) : '';
        _picks = [
          for (final option in question.options)
            (
              world: world,
              art: null,
              icon: null,
              label: option.label,
              onTap: () => _send(option.say, more: true),
            ),
        ];
      });
    } else if (landed.isNotEmpty) {
      setState(() {
        _say = l.thingsLogged(count);
        if (failed) {
          _note = l.didntWork;
        } else if (told.missed.isNotEmpty) {
          _note = l.leftOut(
            told.missed.characters.length > 28
                ? '${told.missed.characters.take(26)}…'
                : told.missed,
          );
        }
      });
    } else if (told.answer != 'none') {
      _pet.act(PetAct.nod);
      final habits = context.read<HabitProvider>();
      final sunday = sundayOf(habits.today);
      setState(() {
        _answer = told.answer;
        _say = told.answer == 'day'
            ? l.yourDaySoFar
            : l.fullDays(
                [
                  for (var d = 0; d < 7; d++)
                    if ((habits.shareOf(addDays(sunday, d)) ?? 0) >= 1) d,
                ].length,
              );
      });
    } else {
      _pet.be(Habitually.think);
      setState(() {
        _say = failed ? l.didntWork : l.didntGetThat;
        _note = l.nothingLoggedPick;
        _picks = _byHand(l);
      });
    }
  }

  void _stuck(AiProblem problem) {
    final l = AppLocalizations.of(context);
    final again = _words;
    _pet.be(problem == AiProblem.failed ? Habitually.sit : Habitually.idle);
    final (say, note) = switch (problem) {
      AiProblem.failed => (l.didntWork, l.keptYourWords),
      AiProblem.limit => (
        l.allUsed(PlusService.instance.isActive),
        l.byHandIsFree,
      ),
      AiProblem.busy => (l.busyToday, l.byHandIsFree),
    };
    setState(() {
      _stage = _Stage.shown;
      _say = say;
      _note = note;
      _picks = problem == AiProblem.failed
          ? [
              (
                world: World.done,
                art: null,
                icon: 'undo',
                label: l.tryAgain,
                onTap: () => _send(again, more: true),
              ),
              (
                world: World.calm,
                art: null,
                icon: 'edit',
                label: l.byHand,
                onTap: () => setState(() {
                  _say = '';
                  _note = '';
                  _picks = _byHand(l);
                }),
              ),
            ]
          : [
              ..._byHand(l),
              if (problem == AiProblem.limit && !PlusService.instance.isActive)
                (
                  world: World.done,
                  art: null,
                  icon: 'plus',
                  label: l.plus,
                  onTap: () => open(context, const PlusScreen()),
                ),
            ];
    });
  }

  List<_Pick> _byHand(AppLocalizations l) {
    _Pick pick(World world, String art, String label, Widget? screen) => (
      world: world,
      art: art,
      icon: null,
      label: label,
      onTap: () {
        // In the place of this screen.
        final navigator = Navigator.of(context);
        navigator.pop();
        screen == null
            ? openWorkout(navigator.context)
            : open(navigator.context, screen);
      },
    );
    return [
      pick(World.water, 'small', l.water, const WaterTrackingScreen()),
      pick(World.food, 'kabsa', l.food, const AddFoodScreen()),
      pick(World.calm, 'bookOpen', l.habits, const HabitGridScreen()),
      pick(World.move, 'dumbbell', l.workout, null),
    ];
  }

  Future<void> _undo(Landed done) async {
    final l = AppLocalizations.of(context);
    HapticFeedback.lightImpact();
    Sounds.play(Sound.undo);
    await done.undo!();
    if (!mounted) return;
    final left = [
      for (final other in _landed)
        if (other != done) other,
    ];
    if (left.isEmpty && _picks.isEmpty) {
      _rest(l.takenBack);
    } else {
      setState(() {
        _landed = left;
        _takenBack.add(done.said);
        _say = l.takenBack;
        _note = '';
      });
    }
    _pet.act(PetAct.nod);
  }

  // ── From the words into the block ──

  Rect? _rectOf(GlobalKey? key, [Rect? part]) {
    final box = key?.currentContext?.findRenderObject();
    final body = _body.currentContext?.findRenderObject();
    if (box is! RenderBox || body is! RenderBox || !box.attached) return null;
    part ??= Offset.zero & box.size;
    return MatrixUtils.transformRect(box.getTransformTo(body), part);
  }

  Future<void> _fly(Landed done) async {
    if (MediaQuery.disableAnimationsOf(context)) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final mark = _marked.indexOf(done.said);
    final patch = mark < 0
        ? null
        : _text.currentState?.patches(mark).firstOrNull;
    final from = patch == null ? null : _rectOf(_text, patch);
    final to = _rectOf(_arts[done.said]);
    if (from == null || to == null) return;
    setState(() => _flying = (from: from, to: to, art: done.art));
    await _flight.forward(from: 0).orCancel.catchError((_) {});
    if (mounted) setState(() => _flying = null);
  }

  Widget _flyingThing(({Rect from, Rect to, String art}) thing) =>
      AnimatedBuilder(
        animation: _flight,
        builder: (context, child) {
          final t = Curves.easeIn.transform(_flight.value);
          final at = Offset.lerp(thing.from.center, thing.to.center, t)!;
          return Positioned(
            // A little up first, like something thrown.
            left: at.dx - thing.to.width / 2,
            top: at.dy - thing.to.height / 2 - 60 * sin(pi * _flight.value),
            child: child!,
          );
        },
        child: IgnorePointer(child: ObjectArt(thing.art, size: thing.to.width)),
      );

  // ── Looks ──

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      onPopInvokedWithResult: (closed, _) {
        if (closed && _helped) offerPlus(Navigator.of(context).context);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: World.night.field,
          body: InWorld(
            World.night,
            child: SafeArea(
              minimum: const EdgeInsets.only(bottom: 14),
              child: Stack(
                key: _body,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: TopIcon(
                            'close',
                            l.close,
                            () => Navigator.pop(context),
                          ),
                        ),
                      ),
                      Expanded(child: _scene(l)),
                      if (!typing)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _ground(l),
                        ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.2,
                          child: _composer(l),
                        ),
                      ),
                      if (typing) const SizedBox(height: 10),
                    ],
                  ),
                  if (_flying case final thing?) _flyingThing(thing),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The words above, and what he says about them below, beside him when there
  /// is room for him.
  Widget _scene(AppLocalizations l) => LayoutBuilder(
    builder: (context, box) {
      final roomy = box.maxHeight >= 300, idle = _stage == _Stage.idle;
      _pet
        ..x = box.maxWidth - 98
        ..scale = (box.maxHeight / 420 * 0.74).clamp(0.4, 0.74);
      final scaler = MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: 1.2);
      return Stack(
        children: [
          if (roomy)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 226,
              child: PetView(_pet),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                  child: LayoutBuilder(
                    builder: (context, free) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.topStart,
                      child: SizedBox(
                        width: free.maxWidth,
                        child: AnimatedOpacity(
                          opacity: _stage == _Stage.thinking ? 0.55 : 1,
                          duration: const Duration(milliseconds: 200),
                          child: Semantics(
                            header: idle,
                            child: _sentence(
                              l,
                              idle ? l.whatDidYouDo : _words,
                              _size(l, free.biggest),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_say.isNotEmpty)
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    22,
                    0,
                    roomy ? 178 : 22,
                    12,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _say,
                          textScaler: scaler,
                          style: TextStyle(
                            fontSize: roomy ? 29 : 23,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (_note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            _note,
                            textScaler: scaler,
                            style: TextStyle(
                              fontSize: roomy ? 18 : 16,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );

  /// The largest type the words fit in, about.
  double _size(AppLocalizations l, Size room) {
    final n =
        (_stage == _Stage.idle ? l.whatDidYouDo : _words).characters.length;
    const sizes = [70.0, 62.0, 50.0, 38.0, 28.0, 23.0, 18.0];
    return sizes.firstWhere((size) {
      if (size == 70 && _stage != _Stage.idle) return false;
      final lines = (n * size * 0.56 / room.width).ceil();
      return lines * size * 1.15 <= min(room.height, 250);
    }, orElse: () => sizes.last);
  }

  /// The sentence, with what became something in the colour of that thing.
  Widget _sentence(AppLocalizations l, String text, double size) {
    final small = text.toLowerCase();
    final marks = <(Mark, Said?)>[];
    void mark(String quote, World world, {Said? said, bool struck = false}) {
      if (quote.isEmpty) return;
      var from = small.indexOf(quote.toLowerCase());
      // The same words can be said twice.
      while (from >= 0 &&
          marks.any((m) => from < m.$1.to && m.$1.from < from + quote.length)) {
        from = small.indexOf(quote.toLowerCase(), from + 1);
      }
      // Lower case can have another length in some languages.
      if (from < 0 || from + quote.length > text.length) return;
      marks.add((
        (
          from: from,
          to: from + quote.length,
          fill: struck
              ? null
              : world == World.night
              ? world.raised
              : world.field,
          ink: struck ? world.quiet : world.ink,
          struck: struck,
        ),
        said,
      ));
    }

    if (_stage == _Stage.shown) {
      for (final done in _landed) {
        mark(done.said.quote, done.world, said: done.said);
      }
      for (final said in _takenBack) {
        mark(said.quote, World.night, struck: true);
      }
      mark(_told.missed, World.night);
      marks.sort((a, b) => a.$1.from.compareTo(b.$1.from));
    }
    _marked = [for (final (_, said) in marks) said];
    return MediaQuery.withNoTextScaling(
      child: MarkedText(
        text,
        key: _text,
        marks: [for (final (mark, _) in marks) mark],
        style: askStyle(l, size).copyWith(height: l.isArabic ? 1.35 : 1.15),
      ),
    );
  }

  /// What lies under his feet: things to say, what was logged, or a choice.
  Widget _ground(AppLocalizations l) {
    if (_stage == _Stage.idle) return _ready(l);
    if (_stage != _Stage.shown) return const SizedBox(height: _tall);
    if (_picks.isNotEmpty) {
      return _Tiles(children: [for (final pick in _picks) _PickTile(pick)]);
    }
    if (_answer != 'none') {
      return _answer == 'day' ? const _DayTile() : const _WeekTile();
    }
    return _landed.isEmpty
        ? const SizedBox(height: _tall)
        : _Tiles(
            children: [
              for (final done in _landed)
                _Block(
                  done,
                  key: ValueKey(done),
                  artKey: _arts.putIfAbsent(done.said, GlobalKey.new),
                  hideArt: _flying != null && done == _landed.last,
                  onUndo: done.undo == null ? null : () => _undo(done),
                ),
            ],
          );
  }

  /// To start from. They only go into the field, because they are not true yet.
  Widget _ready(AppLocalizations l) => Panel.rows(
    children: [
      for (final (i, text) in l.thingsToSay.indexed)
        InkWell(
          onTap: () {
            // A question can be asked as it is.
            if (i == 2) {
              _send(text);
              return;
            }
            _field.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
            _focus.requestFocus();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.2),
              style: const TextStyle(
                fontSize: 20,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
    ],
  );

  Widget _composer(AppLocalizations l) {
    const start = BorderRadiusDirectional.horizontal(
      start: Radius.circular(28),
      end: Radius.circular(8),
    );
    final lime = World.done;
    if (_stage == _Stage.hearing) {
      return Pressable(
        radius: 28,
        onTap: Ears.instance.stop,
        child: Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            color: lime.field,
            borderRadius: BorderRadius.circular(28),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: lime.ink,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
            child: Row(
              children: [
                _Bars(lime.ink),
                const SizedBox(width: 14),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l.hearingYou),
                  ),
                ),
                const SizedBox(width: 10),
                FittedBox(child: Text(l.done)),
              ],
            ),
          ),
        ),
      );
    }
    final written = _field.text.trim().isNotEmpty;
    final busy = _stage == _Stage.thinking;
    return SizedBox(
      height: 76,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: World.night.raised,
                borderRadius: start,
              ),
              child: TextField(
                controller: _field,
                focusNode: _focus,
                enabled: !busy,
                maxLength: 300,
                textInputAction: TextInputAction.send,
                onSubmitted: _send,
                style: TextStyle(fontSize: 21, color: World.night.ink),
                decoration: InputDecoration(
                  hintText: l.orTypeIt,
                  hintStyle: TextStyle(color: World.night.quiet),
                  counterText: '',
                  filled: false,
                  isCollapsed: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Pressable(
            label: written ? l.sendIt : l.speak,
            radius: 28,
            onTap: busy
                ? null
                : written
                ? () => _send(_field.text)
                : _hear,
            child: Container(
              width: 96,
              decoration: BoxDecoration(
                color: busy ? World.night.raised : lime.field,
                borderRadius: const BorderRadiusDirectional.horizontal(
                  start: Radius.circular(8),
                  end: Radius.circular(28),
                ),
              ),
              child: Center(
                child: AppIcon(
                  written ? 'send' : 'mic',
                  size: 34,
                  color: busy ? World.night.quiet : lime.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How tall the ground is with up to three tiles.
const _tall = 184.0;

/// How many tiles there are, which decides how large everything in them is.
class _Count extends InheritedWidget {
  final int count;

  const _Count({required this.count, required super.child});

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Count>()!.count;

  @override
  bool updateShouldNotify(_Count old) => old.count != count;
}

/// Up to three side by side, more in rows of two.
class _Tiles extends StatelessWidget {
  final List<Widget> children;

  const _Tiles({required this.children});

  @override
  Widget build(BuildContext context) {
    final n = children.length;
    final across = n <= 3 ? n : 2, rows = (n / across).ceil();
    final height = switch (rows) {
      <= 2 => _tall,
      3 => _tall + 48,
      _ => rows * (_tall - 3) / 2,
    };
    return _Count(
      count: n,
      child: ConstrainedBox(
        // More than six scroll.
        constraints: const BoxConstraints(maxHeight: _tall + 48),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SingleChildScrollView(
            child: SizedBox(
              height: height,
              child: Column(
                children: [
                  for (var row = 0; row < rows; row++) ...[
                    if (row > 0) const SizedBox(height: 3),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (
                            var i = row * across;
                            i < min(n, (row + 1) * across);
                            i++
                          ) ...[
                            if (i > row * across) const SizedBox(width: 3),
                            Expanded(child: children[i]),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Comes up from below.
class _Rise extends StatelessWidget {
  final Widget child;

  const _Rise({required this.child});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 340,
    ),
    curve: Curves.easeOutCubic,
    builder: (context, t, child) => Transform.translate(
      offset: Offset(0, 46 * (1 - t)),
      child: Opacity(opacity: t, child: child),
    ),
    child: child,
  );
}

/// One thing that was logged, in its colour, with the thing itself in it.
class _Block extends StatelessWidget {
  final Landed done;
  final GlobalKey artKey;
  final bool hideArt;
  final VoidCallback? onUndo;

  const _Block(
    this.done, {
    super.key,
    required this.artKey,
    required this.hideArt,
    required this.onUndo,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final n = _Count.of(context);
    final world = done.world, low = n > 3;
    final level = switch (done.said.kind) {
      SaidKind.water => context.watch<WaterProvider>().percentage,
      SaidKind.food => _share(
        context.watch<FoodProvider>().total.calories,
        context.watch<FitnessProvider>().macroTargets['calories'] ?? 0,
      ),
      _ => null,
    };
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);
    return _Rise(
      child: ColoredBox(
        color: world.field,
        child: InWorld(
          world,
          paint: false,
          child: Stack(
            children: [
              if (level != null)
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: max(0, level - 0.18), end: level),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => FractionallySizedBox(
                      alignment: Alignment.bottomCenter,
                      heightFactor: v,
                      child: ColoredBox(color: world.deep),
                    ),
                  ),
                ),
              PositionedDirectional(
                end: 8,
                bottom: low ? 4 : 8,
                child: SizedBox.square(
                  key: artKey,
                  dimension: switch (n) {
                    1 => 132,
                    2 => 96,
                    3 => 56,
                    _ => 38,
                  },
                  child: hideArt
                      ? null
                      : LayoutBuilder(
                          builder: (_, box) =>
                              ObjectArt(done.art, size: box.maxWidth),
                        ),
                ),
              ),
              PositionedDirectional(
                start: n == 1 ? 18 : 13,
                end: low ? 48 : 10,
                top: n == 1 ? 12 : 8,
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          done.big,
                          maxLines: 1,
                          textScaler: scaler,
                          style: TextStyle(
                            fontSize: switch (n) {
                              1 => 58,
                              2 => 36,
                              _ => 24,
                            },
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsetsDirectional.only(end: low ? 20 : 0),
                        child: Text(
                          done.name,
                          maxLines: low ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          textScaler: scaler,
                          style: TextStyle(
                            fontSize: n < 3 ? 19 : 17,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onUndo != null)
                PositionedDirectional(
                  start: low ? null : 8,
                  bottom: low ? null : 8,
                  end: low ? 0 : null,
                  top: low ? 0 : null,
                  child: Pressable(
                    label: '${l.undo}: ${done.big}, ${done.name}',
                    radius: 18,
                    onTap: onUndo,
                    child: Container(
                      width: 48,
                      height: low ? 42 : 48,
                      decoration: low
                          ? null
                          : BoxDecoration(
                              color: world.ink,
                              borderRadius: BorderRadius.circular(18),
                            ),
                      child: Center(
                        child: AppIcon(
                          'undo',
                          size: 24,
                          color: low ? world.ink : world.field,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static double _share(double part, double whole) =>
      whole <= 0 ? 0 : (part / whole).clamp(0, 1);
}

class _PickTile extends StatelessWidget {
  final _Pick pick;

  const _PickTile(this.pick);

  @override
  Widget build(BuildContext context) {
    final low = _Count.of(context) > 3;
    final picture = switch (pick) {
      (:final String art, world: _, icon: _, label: _, onTap: _) => ObjectArt(
        art,
        size: low ? 46 : 80,
      ),
      (:final String icon, world: _, art: _, label: _, onTap: _) => AppIcon(
        icon,
        size: low ? 32 : 46,
        color: pick.world.ink,
      ),
      _ => null,
    };
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        pick.label,
        style: TextStyle(
          fontSize: picture == null ? 30 : 23,
          height: 1.2,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return _Rise(
      child: InWorld(
        pick.world,
        paint: false,
        child: ColoredBox(
          color: pick.world.field,
          child: Pressable(
            radius: 0,
            onTap: pick.onTap,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Flex(
                direction: low ? Axis.horizontal : Axis.vertical,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (picture != null) ...[
                    picture,
                    const SizedBox(width: 10, height: 10),
                  ],
                  Flexible(child: label),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final food = context.watch<FoodProvider>().total;
    final goals = context.watch<FitnessProvider>().macroTargets;
    final calories = goals['calories'] ?? 0, protein = goals['protein'] ?? 0;
    final bars = [
      (World.water, water.percentage, '${formatNumber(water.totalMl)} ${l.ml}'),
      (
        World.food,
        _Block._share(food.calories, calories),
        '${formatNumber(food.calories)} ${l.kcal}',
      ),
      (
        World.move,
        _Block._share(food.protein, protein),
        l.gramsOfProtein(formatNumber(food.protein), formatNumber(protein)),
      ),
    ];
    return SizedBox(
      height: _tall,
      child: _Rise(
        child: Column(
          children: [
            for (final (i, (world, share, text)) in bars.indexed) ...[
              if (i > 0) const SizedBox(height: 3),
              Expanded(
                child: FillBar(
                  value: share,
                  text: text,
                  world: world,
                  height: double.infinity,
                  radius: BorderRadius.vertical(
                    top: Radius.circular(i == 0 ? 28 : 8),
                    bottom: Radius.circular(i == 2 ? 28 : 8),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// How much of each day's habits were done, and the way to the whole week.
class _WeekTile extends StatelessWidget {
  const _WeekTile();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final habits = context.watch<HabitProvider>();
    final sunday = sundayOf(habits.today);
    return _Rise(
      child: InWorld(
        World.done,
        paint: false,
        child: Container(
          height: _tall,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: World.done.field,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var d = 0; d < 7; d++) ...[
                if (d > 0) const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ColoredBox(
                            color: World.done.deep,
                            child: FractionallySizedBox(
                              widthFactor: 1,
                              alignment: Alignment.bottomCenter,
                              heightFactor:
                                  habits.shareOf(addDays(sunday, d)) ?? 0,
                              child: ColoredBox(color: World.done.ink),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        child: Text(
                          l.weekdayLetters[d],
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 12),
              Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 124),
                  child: BigButton(
                    l.yourWeekButton,
                    small: true,
                    onPressed: () => open(context, const WeekScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Moves while he listens.
class _Bars extends StatefulWidget {
  final Color color;

  const _Bars(this.color);

  @override
  State<_Bars> createState() => _BarsState();
}

class _BarsState extends State<_Bars> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _time.stop() : _time.repeat();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 30,
    child: AnimatedBuilder(
      animation: _time,
      builder: (context, _) => Row(
        children: [
          for (var i = 0; i < 7; i++)
            Container(
              width: 4,
              height: 17 + 11 * sin(2 * pi * (_time.value + i * 0.29)),
              margin: const EdgeInsetsDirectional.only(end: 3),
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    ),
  );
}
