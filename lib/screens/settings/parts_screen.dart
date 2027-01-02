import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/habit_provider.dart';
import '../../services/fasting_service.dart';
import '../../services/parts.dart';
import '../../services/plus_service.dart';
import '../../utils/world.dart';
import '../../widgets/dock.dart';
import '../../widgets/part_tiles.dart';
import '../../widgets/ui.dart';
import '../fasting/fasting_screen.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'reminders_screen.dart';

/// What of the app is shown, with the bar that comes out of it.
class PartsScreen extends StatefulWidget {
  const PartsScreen({super.key});

  @override
  State<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends State<PartsScreen> {
  Future<void> _turn(AppPart part) async {
    final l = AppLocalizations.of(context);
    final parts = context.read<Parts>();
    final on = !parts.shows(part);
    if (!on && !parts.mayHide(part)) return showMessage(context, l.coachStays);
    int ringing() => reminderCountOf(
      context.read<HabitProvider>(),
      context.read<FastingService>(),
    );
    final before = ringing();
    final saved = parts.set(part, on);
    // The same for all of them: the day, and everything that rings in it.
    final followed = followFasting(context);
    if (!on) {
      showMessage(
        context,
        l.partHidden(l.partName(part), rang: ringing() < before),
        onUndo: () {
          if (mounted && !parts.shows(part)) _turn(part);
        },
      );
    }
    await saved;
    await followed;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final parts = context.watch<Parts>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: World.night.field,
        extendBody: true,
        // Keeps messages clear of the bar, which is drawn over them.
        bottomNavigationBar: IgnorePointer(
          child: SizedBox(height: Dock.spaceOf(context)),
        ),
        body: InWorld(
          World.night,
          child: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          TopIcon(
                            'back',
                            MaterialLocalizations.of(context).backButtonTooltip,
                            () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 4),
                          TopTitle(l.yourParts),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          Dock.spaceOf(context) + 16,
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              l.yourPartsNote,
                              style: const TextStyle(fontSize: 19, height: 1.3),
                            ),
                          ),
                          const SizedBox(height: 14),
                          PartTiles(shown: parts.shows, onTap: _turn),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Only to look at.
              Positioned.fill(
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: Dock(
                      index: 0,
                      onTab: (_) {},
                      onDrop: (_) {},
                      canTell: context.watch<PlusService>().hasAi,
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
}
