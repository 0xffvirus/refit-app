import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/parts.dart';
import '../../utils/dates.dart';
import '../../utils/request_sequencer.dart';
import '../../utils/world.dart';
import '../../widgets/dock.dart';
import '../../widgets/ui.dart';
import '../food/add_food_screen.dart';
import '../recipes/recipe_bits.dart';
import '../settings/settings_screen.dart';
import '../today/ask_card.dart';
import '../water_tracker/water_tracking_screen.dart';
import 'days.dart';
import 'habits_story.dart';
import 'intake_story.dart';
import 'lifts_story.dart';
import 'steps_story.dart';
import 'weight_story.dart';

/// Where things are heading, one story at a time.
class ProgressScreen extends StatefulWidget {
  /// Told which world shows behind the dock.
  final ValueNotifier<World>? under;

  const ProgressScreen({super.key, this.under});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  /// More names would not fit beside each other.
  static const _most = 4;

  final _loads = RequestSequencer();
  final _pages = PageController();
  int _page = 0;
  Days? _days;

  /// The parts that are shown, when they were last looked at.
  List<String> _names = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Anything logged elsewhere may change what is shown here.
    context.watch<FitnessProvider>();
    context.watch<FoodProvider>();
    context.watch<WaterProvider>();
    context.watch<Parts>();
    _load();
    final names = [for (final s in _stories) s.name];
    if (!listEquals(names, _names)) {
      _page = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _stories.isEmpty) return;
        if (_pages.hasClients) _pages.jumpToPage(0);
        widget.under?.value = _stories.first.world;
      });
    }
    _names = names;
  }

  /// What is shown of it. Water and food have a place of their own already,
  /// so they only come in when there is room.
  List<({String name, World world, Widget Function(Days) build})> get _stories {
    final l = AppLocalizations.of(context);
    final shows = context.read<Parts>().shows;
    return [
      if (shows(AppPart.workout))
        (name: l.lifts, world: World.move, build: (_) => const LiftsStory()),
      if (shows(AppPart.body))
        (
          name: l.weight,
          world: World.calm,
          build: (days) => WeightStory(days.weight),
        ),
      if (shows(AppPart.habits))
        (name: l.habits, world: World.done, build: (_) => const HabitsStory()),
      if (shows(AppPart.body))
        (
          name: l.steps,
          world: World.wine,
          build: (days) => StepsStory(days.steps),
        ),
      if (shows(AppPart.water))
        (
          name: l.water,
          world: World.water,
          build: (days) => IntakeStory(
            World.water,
            days: days.water,
            goal: context.read<WaterProvider>().dailyGoalMl.toDouble(),
            unit: l.ml,
            log: const WaterTrackingScreen(),
          ),
        ),
      if (shows(AppPart.food))
        (
          name: l.food,
          world: World.food,
          build: (days) => IntakeStory(
            World.food,
            days: days.calories,
            goal: context.read<FitnessProvider>().macroTargets['calories'] ?? 0,
            unit: l.kcal,
            log: const AddFoodScreen(),
          ),
        ),
    ].take(_most).toList();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = _loads.next();
    final to = addDays(DateTime.now(), 0);
    final days = await loadDays(addDays(to, -90), to);
    if (!mounted || !_loads.isCurrent(token)) return;
    setState(() => _days = days);
  }

  void _turned(int page) {
    setState(() => _page = page);
    widget.under?.value = _stories[page].world;
  }

  void _go(int page) {
    HapticFeedback.selectionClick();
    if ((page - _page).abs() > 1 || MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final stories = _stories;
    // Nothing that is shown has a story: then there is no tab for it.
    if (stories.isEmpty) return const SizedBox();
    final world = stories[_page].world;
    final days = _days;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        body: Stack(
          children: [
            if (days != null)
              Positioned.fill(
                child: PageView(
                  controller: _pages,
                  onPageChanged: _turned,
                  children: [
                    for (final story in stories)
                      KeyedSubtree(
                        key: ValueKey(story.name),
                        child: story.build(days),
                      ),
                  ],
                ),
              ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: InWorld(
                  world,
                  paint: false,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 0),
                    child: Row(
                      children: [
                        for (final (i, story) in stories.indexed) ...[
                          if (i > 0) const SizedBox(width: 3),
                          Expanded(
                            child: _tab(
                              world,
                              i,
                              story.name,
                              last: i == stories.length - 1,
                            ),
                          ),
                        ],
                        const SizedBox(width: 2),
                        TopIcon(
                          'settings',
                          l.settings,
                          () => open(context, const SettingsScreen()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(World world, int i, String name, {required bool last}) =>
      Pressable(
        label: name,
        selected: i == _page,
        radius: 8,
        onTap: () => _go(i),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: i == _page ? world.ink : world.deep,
            borderRadius: BorderRadiusDirectional.horizontal(
              start: Radius.circular(i == 0 ? 20 : 8),
              end: Radius.circular(last ? 20 : 8),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.1),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: i == _page ? world.field : world.ink,
              ),
            ),
          ),
        ),
      );
}

/// One page of [ProgressScreen]: what it says, a drawing, and buttons above
/// the dock.
class Story extends StatelessWidget {
  final World world;
  final String title, note;

  /// The part of the height that the words have.
  final double words;

  /// The drawing runs on behind the buttons and the dock. They are then in
  /// the colour of the field, since they lie on the ink.
  final bool bleeds;
  final List<(String, VoidCallback)> buttons;

  /// Gets how much of its height lies behind the buttons.
  final Widget Function(double low) drawing;

  const Story(
    this.world, {
    super.key,
    required this.title,
    required this.note,
    this.words = 0.3,
    this.bleeds = false,
    required this.buttons,
    required this.drawing,
  });

  @override
  Widget build(BuildContext context) => InWorld(
    world,
    child: LayoutBuilder(
      builder: (context, box) {
        final top = MediaQuery.paddingOf(context).top + 66;
        final dock = Dock.spaceOf(context) + 4;
        final low = dock + 52 + 12;
        final said = max(132.0, (box.maxHeight - top - low) * words);
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: top + said + 8,
              bottom: bleeds ? 0 : low,
              child: drawing(bleeds ? low : 0),
            ),
            Positioned(
              left: 22,
              right: 22,
              top: top,
              height: said,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: FittedWords(
                  title: title,
                  note: note,
                  size: AppLocalizations.of(context).isArabic ? 46 : 58,
                  arabic: AppLocalizations.of(context).isArabic,
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: dock,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Row(
                  children: [
                    for (final (i, (label, onTap)) in buttons.indexed) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        flex: i == 0 && buttons.length > 2 ? 3 : 2,
                        child: BigButton(
                          label,
                          small: true,
                          quiet: bleeds,
                          color: world.field,
                          onPressed: onTap,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
