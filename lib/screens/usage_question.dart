import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/usage.dart';
import '../utils/world.dart';
import '../widgets/ui.dart';
import 'plus/plus_screen.dart' show privacyUrl;

/// Asks once whether the parts of the app may be counted. Closing it is a no,
/// and both answers look the same, because only a free yes is a yes.
Future<void> askToCount(BuildContext context) async {
  final usage = Usage.instance;
  if (!usage.available || await usage.allowed != null) return;
  // A child can't agree to this in many countries.
  final age = (await DatabaseService().fetchUserProfile()).age;
  if (age != null && age < 16) return;
  // Something else is on top: the next start will do.
  if (!context.mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
  final l = AppLocalizations.of(context);
  final yes = await showSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CountedNote(),
          const SizedBox(height: 20),
          Row(
            children: [
              for (final answer in [false, true]) ...[
                if (answer) const SizedBox(width: 6),
                Expanded(
                  child: BigButton(
                    answer ? l.yesPlain : l.noPlain,
                    onPressed: () => Navigator.pop(sheet, answer),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
    title: l.mayWeCount,
    world: World.calm,
  );
  await usage.allow(yes ?? false);
}

/// What is counted and what never is, and where to read all of it.
class CountedNote extends StatelessWidget {
  const CountedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const style = TextStyle(fontSize: 18, height: 1.35);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(l.whatIsCounted, style: style),
          Text(l.whatIsNotCounted, style: style),
          Text(l.countingOff, style: style),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: World.of(context).ink,
              padding: EdgeInsets.zero,
              textStyle: style.copyWith(
                fontFamily: 'Zain',
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
            ),
            onPressed: () => launchUrl(Uri.parse(privacyUrl)),
            child: Text(l.privacyPolicy),
          ),
        ],
      ),
    );
  }
}
