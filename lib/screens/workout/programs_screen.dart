import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../providers/workout_provider.dart';
import '../../services/people.dart';
import '../../services/plus_service.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../coach/coach_bits.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import 'import_program_screen.dart';
import 'new_program_screen.dart';
import 'workout_bits.dart';

/// How many anybody can have. One from a coach comes on top of them.
const _freePrograms = 2;

/// Every program there is. A tap changes to another one.
class ProgramsScreen extends StatelessWidget {
  const ProgramsScreen({super.key});

  Future<void> _use(BuildContext context, Program program) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    if (program.id != provider.program?.id) {
      HapticFeedback.selectionClick();
      final undo = await provider.useProgram(program);
      if (!context.mounted) return;
      showMessage(context, l.nowOn(l.nameOfProgram(program)), onUndo: undo);
    }
    Navigator.pop(context);
  }

  Future<void> _more(BuildContext context, Program program) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    final name = l.nameOfProgram(program);
    final what = await showSheet<Future<void> Function()>(
      context,
      Builder(
        builder: (sheet) => Panel.rows(
          children: [
            for (final (title, action) in [
              (l.seeExercises, () => lookAt(context, program, title: name)),
              if (People.instance.available)
                (
                  l.sendToFriend,
                  () => showSheet<void>(
                    context,
                    _Send(program),
                    title: name,
                    world: World.calm,
                  ),
                ),
              (
                l.rename,
                () async {
                  final text = await askText(
                    context,
                    title: l.programName,
                    label: l.programName,
                    value: name,
                    max: DayKind.longest,
                  );
                  if (text != null) {
                    await provider.saveProgram(program.copyWith(name: text));
                  }
                },
              ),
              (
                l.remove,
                () async {
                  final undo = await provider.removeProgram(program);
                  if (!context.mounted) return;
                  showMessage(context, l.programRemoved, onUndo: undo);
                  if (provider.programs.isEmpty) Navigator.pop(context);
                },
              ),
            ])
              ItemRow(title: title, onTap: () => Navigator.pop(sheet, action)),
          ],
        ),
      ),
      title: name,
    );
    if (what != null && context.mounted) await what();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<WorkoutProvider>();
    final programs = provider.programs;
    final full =
        context.watch<PlusService>().locked && programs.length >= _freePrograms;
    void add(Widget screen) {
      if (!full || !needsPlus(context)) open(context, screen);
    }

    return CoachPage(
      world: World.night,
      title: l.yourPrograms,
      foot: Foot(World.night, [
        Expanded(
          child: BigButton(
            l.importWord,
            quiet: true,
            onPressed: () => add(const ImportProgramScreen()),
          ),
        ),
        Expanded(
          child: BigButton(
            l.newProgram,
            quiet: true,
            color: World.done.field,
            ink: World.done.ink,
            onPressed: () => add(const NewProgramScreen()),
          ),
        ),
      ]),
      children: [
        for (final program in programs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _card(
              context,
              l,
              program,
              program.id == provider.program?.id,
            ),
          ),
        if (full) PlusRow(l.morePrograms, l.morePrograms2Free),
      ],
    );
  }

  Widget _card(
    BuildContext context,
    AppLocalizations l,
    Program program,
    bool used,
  ) => Pressable(
    radius: 26,
    scale: 0.98,
    selected: used,
    onTap: () => _use(context, program),
    child: Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 16),
      decoration: BoxDecoration(
        color: World.night.raised,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l.nameOfProgram(program),
                      style: const TextStyle(
                        fontSize: 24,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (used)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: World.done.field,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          l.inUse,
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: World.done.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              TopIcon('more', l.more, () => _more(context, program)),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ProgramWeek(program),
          ),
        ],
      ),
    ),
  );
}

/// Says what a friend gets, and then makes the code.
class _Send extends StatefulWidget {
  final Program program;

  const _Send(this.program);

  @override
  State<_Send> createState() => _SendState();
}

class _SendState extends State<_Send> {
  String? _code, _problem;
  bool _busy = false;

  Future<void> _make() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _problem = null;
    });
    String? code, problem;
    try {
      code = await People.instance.giveProgram(widget.program);
    } on PeopleException catch (e) {
      // The sheet would cover a message.
      problem = e.problem == PeopleProblem.gone
          ? l.programReported
          : peopleProblemText(l, e.problem);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _code = code;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_code case final code?) {
      return CodeSheet(
        code,
        note: l.programCodeNote,
        message: l.programMessage,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
          child: Text(
            l.sendProgramNote,
            style: const TextStyle(fontSize: 19, height: 1.35),
          ),
        ),
        if (_problem case final problem?)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
            child: Semantics(
              liveRegion: true,
              child: Text(
                problem,
                style: const TextStyle(
                  fontSize: 19,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        BigButton(
          _busy ? l.oneMoment : l.makeCode,
          onPressed: _busy ? null : _make,
        ),
      ],
    );
  }
}
