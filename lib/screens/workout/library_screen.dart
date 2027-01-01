import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../figure/figure.dart';
import '../../figure/muscles.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/workout_provider.dart';
import '../../utils/dishes.dart' show normalizeArabic;
import '../../utils/exercises.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import 'exercise_screen.dart';
import 'workout_bits.dart';

/// Every exercise, found by its muscle, its name or what it needs. With
/// [pick] it gives back the key of the one that is tapped, or a typed name.
class LibraryScreen extends StatefulWidget {
  final bool pick;

  const LibraryScreen({super.key, this.pick = false});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _find = TextEditingController();
  Muscle? _muscle;
  Equipment? _equipment;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  void _tap(String key) => widget.pick
      ? Navigator.pop(context, key)
      : open(context, ExerciseScreen(key));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final typed = _find.text.trim();
    final query = normalizeArabic(typed);
    bool matches(String key) {
      if (_equipment != null && exerciseOf(key).equipment != _equipment) {
        return false;
      }
      final e = exerciseOf(key);
      return normalizeArabic(
        [e.ar, e.en, for (final m in mainMuscles(key)) l.muscle(m)].join(' '),
      ).contains(query);
    }

    final all = [
      ...exercises.keys,
      // Those people typed themselves.
      for (final key in context.read<WorkoutProvider>().recentExercises)
        if (!exercises.containsKey(key)) key,
    ].where(matches);
    final byMuscle = query.isEmpty ? _muscle : null;
    final found = [
      for (final key in all)
        if (byMuscle == null || mainMuscles(key).contains(byMuscle)) key,
    ];
    final also = [
      if (byMuscle != null)
        for (final key in all)
          if (helpingMuscles(key).contains(byMuscle)) key,
    ];
    final known = all.any(
      (key) => [
        exerciseOf(key).ar,
        exerciseOf(key).en,
      ].any((name) => normalizeArabic(name) == query),
    );

    return Scaffold(
      backgroundColor: World.night.field,
      body: InWorld(
        World.night,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    TopIcon(
                      widget.pick ? 'close' : 'back',
                      widget.pick
                          ? MaterialLocalizations.of(context).closeButtonTooltip
                          : MaterialLocalizations.of(context).backButtonTooltip,
                      () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 4),
                    TopTitle(widget.pick ? l.addExercise : l.exercises),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    12,
                    4,
                    12,
                    24 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  children: [
                    TextField(
                      controller: _find,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l.findExercise,
                        prefixIcon: const Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: 18,
                            end: 10,
                          ),
                          child: AppIcon('search', size: 24),
                        ),
                        prefixIconConstraints: const BoxConstraints(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 18, 6, 14),
                      child: Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          query.isNotEmpty
                              ? l.found(found.length)
                              : _muscle == null
                              ? l.touchMuscle
                              : l.muscle(_muscle!),
                          style: askStyle(l, 42),
                        ),
                      ),
                    ),
                    if (query.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Center(
                          child: BodyMap(
                            {?_muscle: 1},
                            height: 280,
                            picked: _muscle,
                            name: l.muscle,
                            onPick: (m) {
                              HapticFeedback.selectionClick();
                              setState(() => _muscle = _muscle == m ? null : m);
                            },
                          ),
                        ),
                      ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          for (final (i, name) in l.equipment.indexed) ...[
                            if (i > 0) const SizedBox(width: 6),
                            _chip(
                              name,
                              i == 0 ? null : Equipment.values[i - 1],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final key in found) _row(l, key),
                    if (also.isNotEmpty) ...[
                      SectionLabel(l.alsoWorks),
                      for (final key in also) _row(l, key),
                    ],
                    if (widget.pick && typed.isNotEmpty && !known)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Panel.rows(
                          children: [
                            ItemRow(
                              title: l.useName(typed),
                              trailing: const AppIcon('plus', size: 24),
                              onTap: () => _tap(typed),
                            ),
                          ],
                        ),
                      )
                    else if (found.isEmpty && also.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 16, 6, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.nothingFound,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              l.nothingFoundNote,
                              style: TextStyle(
                                fontSize: 19,
                                color: World.night.quiet,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String name, Equipment? value) {
    final on = _equipment == value;
    return Pressable(
      radius: 16,
      selected: on,
      onTap: () => setState(() => _equipment = value),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: on ? World.night.ink : World.night.raised,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            name,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: on ? World.night.field : World.night.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(AppLocalizations l, String key) => ExerciseRow(
    key,
    note: l.muscles(mainMuscles(key)),
    trailing: widget.pick ? const AppIcon('plus', size: 26) : null,
    onTap: () => _tap(key),
  );
}
