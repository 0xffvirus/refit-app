import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../services/plus_service.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'plus_screen.dart';

/// Shows Plus instead of what belongs to it. False when nothing is closed.
bool needsPlus(BuildContext context) {
  if (!PlusService.instance.locked) return false;
  open(context, const PlusScreen());
  return true;
}

/// Says that what it stands on belongs to Plus.
class PlusMark extends StatelessWidget {
  const PlusMark({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: World.done.field,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      AppLocalizations.of(context).plusWord,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      style: TextStyle(
        fontSize: 17,
        height: 1.2,
        fontWeight: FontWeight.w800,
        color: World.done.ink,
      ),
    ),
  );
}

/// A row that opens Plus, for what would be here with it.
class PlusRow extends StatelessWidget {
  final String title, note;
  final String? art;

  const PlusRow(this.title, this.note, {super.key, this.art});

  /// Only where something is closed.
  static bool shownIn(BuildContext context) =>
      context.watch<PlusService>().locked;

  @override
  Widget build(BuildContext context) => Panel.rows(
    children: [
      ItemRow(
        art: art,
        title: title,
        subtitle: note,
        trailing: const PlusMark(),
        onTap: () => needsPlus(context),
      ),
    ],
  );
}
