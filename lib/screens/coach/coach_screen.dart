import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/people.dart';
import '../../models/program.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/people.dart';
import '../../services/usage.dart';
import '../../utils/number_input.dart';
import '../../utils/undo.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'coach_bits.dart';
import 'helping_screen.dart';
import 'sharing_screen.dart';

/// The coach: the last letter, brought by a pet of their own, and what they
/// suggest. Nothing changes until it is accepted. Without a coach, the way to
/// one.
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  @override
  void initState() {
    super.initState();
    Usage.instance.count(Used.coach);
  }

  @override
  Widget build(BuildContext context) => WithPeople(
    (context, people) => switch (people.mine?.coach) {
      final coach? => _Visit(coach),
      null => const _Connect(),
    },
  );
}

/// Six letters from the coach's phone. Nothing is shared before it has been
/// said what.
class _Connect extends StatefulWidget {
  const _Connect();

  @override
  State<_Connect> createState() => _ConnectState();
}

class _ConnectState extends State<_Connect> {
  final _code = TextEditingController();
  bool _busy = false, _wrong = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final l = AppLocalizations.of(context);
    final code = _code.text.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (code.length != 6) return setState(() => _wrong = true);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _wrong = false;
    });
    try {
      if (!await haveName(context) || !mounted) return;
      // A new account of an older phone may have a coach already.
      late final String name;
      final there = await tryPeople(
        context,
        () async => name = await People.instance.find(code),
        gone: l.codeGone,
      );
      final habits = [for (final h in await People.habitsToShare()) h.name];
      if (!there || !mounted) return;
      final yes = await showSheet<bool>(
        context,
        _Found(habits),
        title: l.foundPerson(name),
        world: World.calm,
      );
      if (yes != true || !mounted) return;
      await tryPeople(
        context,
        () => People.instance.connect(code, {
          Share.food,
          Share.water,
          Share.workouts,
          Share.habits,
        }),
        gone: l.codeGone,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CoachPage(
      world: World.move,
      title: l.coach,
      children: [
        Headline(l.whoIsOnYourSide, note: l.whoIsNote),
        const _Scene(pets: 1),
        const SizedBox(height: 16),
        TextField(
          controller: _code,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 12,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: 4,
            color: World.move.ink,
          ),
          cursorColor: World.move.ink,
          decoration: InputDecoration(
            counterText: '',
            labelText: l.theirCode,
            labelStyle: TextStyle(color: World.move.ink, letterSpacing: 0),
            floatingLabelStyle: TextStyle(
              color: World.move.ink,
              letterSpacing: 0,
            ),
            hintText: l.codeHint,
            hintStyle: TextStyle(color: World.move.ink.withValues(alpha: 0.4)),
            filled: true,
            fillColor: World.move.light,
            errorText: _wrong ? l.codeWrong : null,
            errorStyle: TextStyle(color: World.move.ink, letterSpacing: 0),
          ),
          onSubmitted: (_) => _find(),
        ),
        const SizedBox(height: 8),
        BigButton(
          _busy ? l.oneMoment : l.findThem,
          onPressed: _busy ? null : _find,
        ),
        const SizedBox(height: 14),
        Panel.rows(
          children: [
            ItemRow(
              art: 'whistle',
              title: l.imTheCoach,
              subtitle: l.imTheCoachNote,
              onTap: () => open(context, const HelpingScreen()),
            ),
          ],
        ),
      ],
    );
  }
}

class _Found extends StatelessWidget {
  /// By name, because only the person knows which ones are private.
  final List<String> habits;

  const _Found(this.habits);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
          child: Text(
            [
              l.foundNote,
              if (habits.isNotEmpty) l.habitsTheySee(l.listed(habits)),
            ].join('\n\n'),
            style: const TextStyle(fontSize: 20, height: 1.35),
          ),
        ),
        BigButton(l.connect, onPressed: () => Navigator.pop(context, true)),
        const SizedBox(height: 6),
        BigButton(
          l.notThem,
          quiet: true,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}

class _Visit extends StatefulWidget {
  final Coach coach;

  const _Visit(this.coach);

  @override
  State<_Visit> createState() => _VisitState();
}

class _VisitState extends State<_Visit> {
  bool _busy = false;

  Coach get _coach => widget.coach;

  @override
  void initState() {
    super.initState();
    // Says that the letters were read. Offline they stay new.
    People.instance.look(_coach.link).then((_) {}, onError: (_) {});
  }

  Future<bool> _do(Future<void> Function() action) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final done = await tryPeople(context, action);
    if (mounted) setState(() => _busy = false);
    return done;
  }

  Future<void> _reply(String text) async {
    final said = AppLocalizations.of(context).sent;
    final done = await _do(() async {
      await People.instance.write(_coach.link, text);
      await People.instance.sync();
    });
    if (done && mounted) showMessage(context, said);
  }

  Future<void> _write() async {
    final l = AppLocalizations.of(context);
    final text = await askText(
      context,
      title: l.writeTo(_coach.name),
      label: l.yourWords,
      max: 300,
      button: l.sendIt,
    );
    if (text != null && mounted) await _reply(text);
  }

  Future<void> _more() async {
    final l = AppLocalizations.of(context);
    final what = await showSheet<String>(
      context,
      Builder(
        builder: (sheet) => Panel.rows(
          children: [
            for (final (key, art, title) in [
              ('sees', 'lock', l.whatTheySee(_coach.name)),
              ('helping', 'whistle', l.peopleICoach),
              ('report', 'letter', l.report),
              ('stop', 'key', l.stopSharing),
            ])
              ItemRow(
                art: art,
                title: title,
                onTap: () => Navigator.pop(sheet, key),
              ),
          ],
        ),
      ),
      title: _coach.name,
    );
    if (!mounted) return;
    switch (what) {
      case 'sees':
        open(context, const SharingScreen());
      case 'helping':
        open(context, const HelpingScreen());
      case 'report':
        await reportPerson(context, _coach.link);
      case 'stop':
        await stopWith(context, _coach.link, _coach.name);
    }
  }

  // ── What was suggested ──

  double _goalNow(GoalKind goal) => switch (goal) {
    GoalKind.water => context.read<WaterProvider>().dailyGoalMl.toDouble(),
    GoalKind.steps => context.read<FitnessProvider>().stepGoal.toDouble(),
    _ => context.read<FitnessProvider>().macroTargets[goal.name] ?? 0,
  };

  static Future<void> _setGoal(
    WaterProvider water,
    FitnessProvider fitness,
    GoalKind goal,
    double amount,
  ) async {
    switch (goal) {
      case GoalKind.water:
        await water.setGoal(amount.round());
      case GoalKind.steps:
        await fitness.updateStepGoal(amount.round());
      case GoalKind.calories || GoalKind.protein:
        final now = {...fitness.macroTargets, goal.name: amount};
        await fitness.updateMacroTargets(
          calories: now['calories'] ?? 0,
          protein: now['protein'] ?? 0,
          carbs: now['carbs'] ?? 0,
          fat: now['fat'] ?? 0,
        );
    }
  }

  /// Answers a suggestion, and does it on this phone once the coach's server
  /// knows.
  Future<void> _answer(
    Note note,
    bool taken, {
    String? saying,
    Future<Undo?> Function()? use,
  }) async {
    final done = await _do(() => People.instance.answer(note.id, taken));
    if (!done) return;
    // Also when the screen was left: the coach was told already.
    final back = taken ? await use?.call() : null;
    if (!mounted || saying == null) return;
    showMessage(
      context,
      saying,
      onUndo: taken && back == null
          ? null
          : () async {
              await back?.call();
              if (mounted) {
                await _do(() => People.instance.answer(note.id, null));
              }
            },
    );
  }

  Widget _goal(AppLocalizations l, Note note) {
    final goal = note.goal;
    final look = goalLooks[goal]!;
    final unit = l.goalUnit(goal.name);
    final now = _goalNow(goal);
    final water = context.read<WaterProvider>();
    final fitness = context.read<FitnessProvider>();
    return _Card(
      world: look.world,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.goalEveryDay(goal.name), style: _cardTitle),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: BigNumber(formatNumber(note.amount), unit, size: 74),
                  ),
                ],
              ),
            ),
            ObjectArt(look.art, size: 84),
          ],
        ),
        Text(switch (note.taken) {
          true => l.yoursNow,
          false => l.youKeptYours,
          null => now > 0 ? l.nowIs('${formatNumber(now)} $unit') : '',
        }, style: const TextStyle(fontSize: 19, height: 1.3)),
        if (note.taken == null)
          _answers(
            no: (
              l.keepMine,
              () => _answer(note, false, saying: l.youKeptYours),
            ),
            yes: (
              l.accept,
              () => _answer(
                note,
                true,
                saying: l.newGoalSet,
                use: () async {
                  await _setGoal(water, fitness, goal, note.amount);
                  return () => _setGoal(water, fitness, goal, now);
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _program(AppLocalizations l, Note note, Program program) {
    final provider = context.read<WorkoutProvider>();
    return _Card(
      world: World.night,
      children: [
        Text(switch (note.taken) {
          true => l.programYours,
          false => l.programKeptOut,
          null => l.programForYou,
        }, style: _cardTitle),
        Text(
          l.daysAWeek(program.days.where((d) => d != DayKind.rest).length),
          style: const TextStyle(fontSize: 19, height: 1.3),
        ),
        ProgramWeek(program),
        if (note.taken == null) ...[
          _answers(
            no: (l.lookFirst, () => _look(l, program)),
            yes: (
              l.useIt,
              () => _answer(
                note,
                true,
                saying: l.programYours,
                use: () async {
                  final before = provider.program;
                  await provider.saveProgram(program);
                  return before == null
                      ? null
                      : () => provider.saveProgram(before);
                },
              ),
            ),
          ),
          BigButton(
            l.keepMyProgram,
            quiet: true,
            small: true,
            onPressed: _busy
                ? null
                : () => _answer(note, false, saying: l.programKeptOut),
          ),
        ],
      ],
    );
  }

  Future<void> _look(AppLocalizations l, Program program) => showSheet<void>(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final day in {...program.days}..remove(DayKind.rest)) ...[
          SectionLabel(l.dayName(day)),
          for (final item in program.listOf(day))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                l.listed([nameOf(l, item.exercise), planWords(l, item, 0)]),
                style: const TextStyle(fontSize: 19, height: 1.3),
              ),
            ),
        ],
      ],
    ),
    title: l.programForYou,
  );

  Widget _answers({
    required (String, VoidCallback) no,
    required (String, VoidCallback) yes,
  }) => Row(
    children: [
      Expanded(
        child: BigButton(no.$1, quiet: true, onPressed: _busy ? null : no.$2),
      ),
      const SizedBox(width: 6),
      Expanded(child: BigButton(yes.$1, onPressed: _busy ? null : yes.$2)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final notes = _coach.notes;
    final words = notes.where((n) => n.fromCoach && n.kind == NoteKind.note);
    final last = words.firstOrNull;
    // Only the newest of each kind counts.
    final goals = [
      for (final goal in GoalKind.values)
        ?notes
            .where(
              (n) => n.fromCoach && n.kind == NoteKind.goal && n.goal == goal,
            )
            .firstOrNull,
    ];
    final program = notes
        .where((n) => n.fromCoach && n.kind == NoteKind.program)
        .firstOrNull;
    final reply = notes
        .where((n) => !n.fromCoach && (last == null || n.at.isAfter(last.at)))
        .firstOrNull;
    final looked = _coach.lookedAt;
    return CoachPage(
      world: World.move,
      title: l.letterFrom(_coach.name),
      onMore: _more,
      children: [
        if (last == null)
          Headline(l.nothingYet, note: l.nothingYetNote(_coach.name))
        else
          Headline(last.text, note: whenWords(l, last.at)),
        _Scene(pets: 2, letter: last != null, answered: reply != null),
        const SizedBox(height: 3),
        if (reply != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
            child: Text(
              l.youSaid(reply.text),
              style: const TextStyle(fontSize: 20, height: 1.35),
            ),
          ),
        Wrap(
          spacing: 3,
          runSpacing: 3,
          children: [
            if (last != null && reply == null)
              for (final text in l.quickReplies)
                _ReplyButton(text, _busy ? null : () => _reply(text)),
            _ReplyButton(l.writeBack, _busy ? null : _write, quiet: true),
          ],
        ),
        const SizedBox(height: 18),
        for (final note in goals) _goal(l, note),
        if (program != null)
          if (programOf(program) case final readable?)
            _program(l, program, readable),
        const SizedBox(height: 6),
        Panel.rows(
          children: [
            ItemRow(
              art: 'lock',
              title: looked == null
                  ? l.notLooked(_coach.name)
                  : l.lookedAt(_coach.name, whenWords(l, looked)),
              subtitle: l.seesOf(_coach.sees.length, Share.values.length),
              onTap: () => open(context, const SharingScreen()),
            ),
          ],
        ),
        if (words.length > 1) ...[
          const SizedBox(height: 18),
          for (final note in words.skip(1))
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
              child: Text(
                '${whenWords(l, note.at)}\n${note.text}',
                style: const TextStyle(fontSize: 18, height: 1.35),
              ),
            ),
        ],
      ],
    );
  }
}

const _cardTitle = TextStyle(
  fontSize: 23,
  height: 1.25,
  fontWeight: FontWeight.w800,
);

class _Card extends StatelessWidget {
  final World world;
  final List<Widget> children;

  const _Card({required this.world, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InWorld(
      world,
      paint: false,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: world.field,
          borderRadius: BorderRadius.circular(34),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: children,
        ),
      ),
    ),
  );
}

class _ReplyButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool quiet;

  const _ReplyButton(this.text, this.onTap, {this.quiet = false});

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return Pressable(
      onTap: onTap,
      radius: 20,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: quiet ? world.deep : world.ink,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            text,
            style: TextStyle(
              fontSize: 20,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: quiet ? world.ink : world.field,
            ),
          ),
        ),
      ),
    );
  }
}

/// A hill with the own pet on it, and the coach's when there is one.
class _Scene extends StatefulWidget {
  final int pets;
  final bool letter, answered;

  const _Scene({
    required this.pets,
    this.letter = false,
    this.answered = false,
  });

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> {
  static const _height = 220.0;

  final _mine = Pet(x: 0, y: _height - 20, scale: 0.72, flip: true);
  final _theirs = Pet(x: 0, y: _height - 18, scale: 0.72, instead: 'letter');

  @override
  void initState() {
    super.initState();
    _settle();
  }

  @override
  void didUpdateWidget(_Scene old) {
    super.didUpdateWidget(old);
    if (old.letter == widget.letter && old.answered == widget.answered) return;
    _settle();
    if (widget.answered && !old.answered) _theirs.act(PetAct.nod);
  }

  /// The letter goes from one to the other once it is answered.
  void _settle() {
    final held = widget.pets == 2 && widget.letter;
    held && widget.answered
        ? _mine.be(Habitually.hold, item: 'letter', size: 0.62)
        : _mine.be(Habitually.idle);
    held && !widget.answered
        ? _theirs.be(Habitually.hold, item: 'letter', size: 0.62)
        : _theirs.be(Habitually.idle);
  }

  @override
  void dispose() {
    _mine.dispose();
    _theirs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, box) {
          _mine.x = box.maxWidth * (widget.pets == 2 ? 0.76 : 0.56);
          _theirs.x = box.maxWidth * 0.25;
          return ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: RecipeGround(
                      World.move,
                      _height - 56,
                      mirror: Directionality.of(context) == TextDirection.rtl,
                      sun: true,
                    ),
                  ),
                ),
                if (widget.pets == 2)
                  Positioned.fill(
                    child: InWorld(
                      World.visitor,
                      paint: false,
                      child: PetView(_theirs),
                    ),
                  ),
                Positioned.fill(child: PetView(_mine)),
              ],
            ),
          );
        },
      ),
    ),
  );
}
