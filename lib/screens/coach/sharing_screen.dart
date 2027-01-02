import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../models/people.dart';
import '../../services/people.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'coach_bits.dart';

/// The top is what the coach sees of today. Switch something off and it goes
/// there as well.
class SharingScreen extends StatefulWidget {
  const SharingScreen({super.key});

  @override
  State<SharingScreen> createState() => _SharingScreenState();
}

class _SharingScreenState extends State<SharingScreen> {
  SharedDay? _today;
  List<Habit> _habits = const [];
  Set<String> _hidden = const {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final days = await People.lastDays({...Share.values});
    final habits = await People.habitsToShare();
    final hidden = await People.hiddenHabits();
    if (!mounted) return;
    setState(() {
      _today = SharedDay.fromJson(days.last);
      _habits = habits;
      _hidden = hidden;
    });
  }

  Future<void> _hide(String habit, bool hide) async {
    final hidden = hide ? {..._hidden, habit} : ({..._hidden}..remove(habit));
    setState(() => _busy = true);
    await tryPeople(context, () => People.instance.hideHabits(hidden));
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _set(Set<Share> sees) async {
    setState(() => _busy = true);
    await tryPeople(context, () => People.instance.share(sees));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => WithPeople((context, people) {
    final l = AppLocalizations.of(context);
    final coach = people.mine?.coach;
    if (coach == null) return const Scaffold();
    return CoachPage(
      world: World.calm,
      title: l.whatTheySee(coach.name),
      children: [
        DayTiles(sees: coach.sees, day: _today, all: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 18),
          child: Text(
            l.sharingNote,
            style: const TextStyle(fontSize: 18, height: 1.35),
          ),
        ),
        Panel.rows(
          children: [
            for (final share in Share.values)
              ToggleRow(
                l.shareName(share.name),
                subtitle: l.shareNote(share.name),
                value: coach.sees.contains(share),
                onChanged: _busy
                    ? null
                    : (on) => _set(
                        on
                            ? {...coach.sees, share}
                            : ({...coach.sees}..remove(share)),
                      ),
              ),
          ],
        ),
        if (coach.sees.contains(Share.habits) && _habits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 20, 6, 10),
            child: Text(
              l.whichHabits,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
          Panel.rows(
            children: [
              for (final habit in _habits)
                ToggleRow(
                  habit.name,
                  value: !_hidden.contains(habit.id),
                  onChanged: _busy ? null : (on) => _hide(habit.id, !on),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        BigButton(
          l.stopSharing,
          quiet: true,
          onPressed: _busy
              ? null
              : () async {
                  final stopped = await stopWith(
                    context,
                    coach.link,
                    coach.name,
                  );
                  if (stopped && context.mounted) Navigator.pop(context);
                },
        ),
      ],
    );
  });
}
