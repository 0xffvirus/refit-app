import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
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
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    People.lastDays({...Share.values}).then((days) {
      if (mounted) setState(() => _today = SharedDay.fromJson(days.last));
    });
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
