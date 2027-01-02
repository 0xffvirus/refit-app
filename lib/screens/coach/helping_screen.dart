import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart' as share;
import '../../l10n/app_localizations.dart';
import '../../models/people.dart';
import '../../providers/workout_provider.dart';
import '../../services/people.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../plus/plus_lock.dart';
import '../workout/workout_bits.dart';
import 'coach_bits.dart';

/// Everyone this person coaches, in the order they came. No scores, and no
/// order of best to worst.
class HelpingScreen extends StatefulWidget {
  const HelpingScreen({super.key});

  @override
  State<HelpingScreen> createState() => _HelpingScreenState();
}

class _HelpingScreenState extends State<HelpingScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    People.instance.sync().then((_) {}, onError: (_) {});
  }

  Future<void> _give() async {
    final helped = People.instance.mine?.people ?? const [];
    if (helped.isNotEmpty && needsPlus(context)) return;
    setState(() => _busy = true);
    try {
      if (!await haveName(context) || !mounted) return;
      late final String code;
      final made = await tryPeople(
        context,
        () async => code = await People.instance.makeCode(),
      );
      if (made && mounted) {
        await showSheet<void>(
          context,
          _Code(code),
          title: AppLocalizations.of(context).giveCode,
          world: World.calm,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => WithPeople((context, people) {
    final l = AppLocalizations.of(context);
    final helped = people.mine?.people ?? const [];
    return CoachPage(
      world: World.night,
      title: l.peopleICoach,
      foot: Foot(World.night, [
        Expanded(
          child: BigButton(
            _busy ? l.oneMoment : l.giveCode,
            quiet: true,
            color: World.done.field,
            ink: World.done.ink,
            onPressed: _busy ? null : _give,
          ),
        ),
      ]),
      children: [
        if (helped.isEmpty)
          Headline(l.nobodyYet, note: l.nobodyYetNote)
        else ...[
          Panel.rows(
            children: [
              for (final p in helped)
                ItemRow(
                  art: p.unread > 0 ? 'letter' : 'whistle',
                  title: p.name,
                  subtitle: l.listed([
                    if (p.unread > 0) l.wroteBack,
                    if (p.sharedAt case final at?)
                      l.lastShared(whenWords(l, at))
                    else
                      l.nothingShared,
                  ]),
                  onTap: () => open(context, PersonScreen(p)),
                ),
            ],
          ),
          if (PlusRow.shownIn(context)) ...[
            const SizedBox(height: 12),
            PlusRow(l.morePeople, l.morePeopleNote, art: 'whistle'),
          ],
        ],
      ],
    );
  });
}

class _Code extends StatelessWidget {
  final String code;

  const _Code(this.code);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = '${code.substring(0, 3)} ${code.substring(3)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: code.split('').join(' '),
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              shown,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 76,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 20),
          child: Text(
            l.codeWorksOnce,
            style: const TextStyle(fontSize: 19, height: 1.35),
          ),
        ),
        BigButton(
          l.sendCode,
          onPressed: () {
            final box = context.findRenderObject()! as RenderBox;
            share.Share.share(
              l.codeMessage(shown),
              // Needed on an iPad.
              sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
            );
          },
        ),
      ],
    );
  }
}

/// One person's last week, and what was said.
class PersonScreen extends StatefulWidget {
  final Helped person;

  const PersonScreen(this.person, {super.key});

  @override
  State<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends State<PersonScreen> {
  Look? _look;
  bool _busy = true;
  int _day = 0;

  Helped get _person => widget.person;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({bool first = false}) async {
    final done = await tryPeople(context, () async {
      final look = await People.instance.look(_person.link);
      _look = look;
      if (first) _day = look.days.length - 1;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    // They ended it, or there is no connection.
    if (!done && _look == null) Navigator.pop(context);
  }

  Future<void> _send(Future<void> Function() action) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final done = await tryPeople(context, action);
    if (!mounted) return;
    if (!done) return setState(() => _busy = false);
    showMessage(context, l.sent);
    await _load();
  }

  Future<void> _write() async {
    final l = AppLocalizations.of(context);
    final text = await askText(
      context,
      title: l.writeTo(_person.name),
      label: l.yourWords,
      max: 300,
      button: l.sendIt,
    );
    if (text != null && mounted) {
      await _send(() => People.instance.write(_person.link, text));
    }
  }

  Future<void> _suggest() async {
    final l = AppLocalizations.of(context);
    final goal = await showSheet<GoalKind>(
      context,
      Builder(
        builder: (sheet) => Panel.rows(
          children: [
            for (final goal in GoalKind.values)
              ItemRow(
                art: goalLooks[goal]!.art,
                title: l.goalEveryDay(goal.name),
                onTap: () => Navigator.pop(sheet, goal),
              ),
          ],
        ),
      ),
      title: l.suggestGoal,
    );
    if (goal == null || !mounted) return;
    final look = goalLooks[goal]!;
    final today = _look?.days.lastOrNull;
    final now = switch (goal) {
      GoalKind.water => today?.water?.goal,
      GoalKind.calories => today?.food?.goal,
      _ => null,
    };
    final amount = await askWheel(
      context,
      title: l.goalEveryDay(goal.name),
      unit: l.goalUnit(goal.name),
      min: look.step.toDouble(),
      max: look.most.toDouble(),
      step: look.step.toDouble(),
      value: now != null && now > 0 ? now : look.most / 3,
      note: now != null && now > 0
          ? l.nowIsTheirs('${formatNumber(now)} ${l.goalUnit(goal.name)}')
          : null,
      button: l.sendIt,
      world: look.world,
    );
    if (amount != null && mounted) {
      await _send(() => People.instance.suggest(_person.link, goal, amount));
    }
  }

  Future<void> _program() async {
    final program = context.read<WorkoutProvider>().program;
    if (program == null) {
      return showMessage(context, AppLocalizations.of(context).noProgramYet);
    }
    await _send(() => People.instance.sendProgram(_person.link, program));
  }

  Future<void> _more() async {
    final l = AppLocalizations.of(context);
    final report = await showSheet<bool>(
      context,
      Builder(
        builder: (sheet) => Panel.rows(
          children: [
            ItemRow(
              art: 'letter',
              title: l.report,
              onTap: () => Navigator.pop(sheet, true),
            ),
            ItemRow(
              art: 'key',
              title: l.stopIt,
              onTap: () => Navigator.pop(sheet, false),
            ),
          ],
        ),
      ),
      title: _person.name,
    );
    if (report == null || !mounted) return;
    final ended = report
        ? await reportPerson(context, _person.link)
        : await stopWith(context, _person.link, _person.name);
    if (ended && mounted) Navigator.pop(context);
  }

  String _noteWords(AppLocalizations l, Note note) => switch (note.kind) {
    NoteKind.note => note.text,
    NoteKind.goal =>
      '${l.goalEveryDay(note.goal.name)}: '
          '${formatNumber(note.amount)} ${l.goalUnit(note.goal.name)}',
    NoteKind.program => l.programForYou,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final look = _look;
    final days = look?.days ?? const <SharedDay>[];
    return CoachPage(
      world: World.night,
      title: _person.name,
      onMore: _more,
      foot: Foot(World.night, [
        Expanded(
          child: BigButton(
            l.writeTo(_person.name),
            quiet: true,
            color: World.done.field,
            ink: World.done.ink,
            onPressed: _busy ? null : _write,
          ),
        ),
      ]),
      children: [
        if (look == null)
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          if (days.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 20),
              child: Text(
                l.nothingShared,
                style: const TextStyle(fontSize: 20),
              ),
            )
          else ...[
            Row(
              children: [
                for (final (i, day) in days.indexed) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: Semantics(
                      label: l.longDate(day.day),
                      child: Choice(
                        label: l.weekdaysShort[day.day.weekday % 7],
                        selected: i == _day,
                        onTap: () => setState(() => _day = i),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            DayTiles(sees: look.sees, day: days[_day]),
            if (look.sharedAt case final at?)
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 6, 18),
                child: Text(
                  l.lastShared(whenWords(l, at)),
                  style: TextStyle(fontSize: 17, color: World.night.quiet),
                ),
              ),
          ],
          Panel.rows(
            children: [
              ItemRow(
                art: 'clipboard',
                title: l.suggestGoal,
                onTap: _busy ? null : _suggest,
              ),
              ItemRow(
                art: 'dumbbell',
                title: l.sendProgram,
                onTap: _busy ? null : _program,
              ),
            ],
          ),
          if (look.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            SectionLabel(l.lettersBetween),
            Panel.rows(
              children: [
                for (final note in look.notes)
                  ItemRow(
                    title: _noteWords(l, note),
                    subtitle: l.listed([
                      note.fromCoach ? l.you : _person.name,
                      whenWords(l, note.at),
                      if (note.fromCoach && note.kind != NoteKind.note)
                        switch (note.taken) {
                          true => l.saidYes,
                          false => l.saidNo,
                          null => l.noAnswer,
                        },
                    ]),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
