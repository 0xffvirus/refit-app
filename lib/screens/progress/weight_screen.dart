import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../services/database_service.dart';
import '../../services/plus_service.dart';
import '../../utils/dates.dart';
import '../../utils/request_sequencer.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import '../today/ask_card.dart';
import '../workout/workout_bits.dart';
import 'body_screen.dart';
import 'hill.dart';
import 'plan_screen.dart';
import 'weight_sheet.dart';
import 'weight_story.dart';

/// Every weight there is, for a screen that shows them.
mixin _Weights<T extends StatefulWidget> on State<T> {
  final _loads = RequestSequencer();
  Map<String, double>? weight;

  /// The point that is picked, or null for the last one.
  int? _at;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watch<FitnessProvider>();
    _load();
  }

  Future<void> _load() async {
    final token = _loads.next();
    final all = await DatabaseService().fetchDailyValues(
      'weight_entries',
      'weight',
      DateTime(2000),
      DateTime.now(),
    );
    if (!mounted || !_loads.isCurrent(token) || mapEquals(all, weight)) return;
    setState(() {
      weight = all;
      _at = null;
    });
  }
}

/// Weight over a month or over everything, with the goal.
class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key});

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> with _Weights {
  static const _foot = 108.0;

  int? _range = 91;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final goal = context.watch<FitnessProvider>().weightGoal;
    final weight = this.weight;
    final points = weight == null
        ? const <WeightPoint>[]
        : weightPoints(weight, _range);
    final at = _at ?? points.length - 1;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.calm.field,
        extendBody: true,
        body: InWorld(
          World.calm,
          child: SafeArea(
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
                      TopTitle(l.weight),
                      TopIcon(
                        'edit',
                        goal == null ? l.goal : '${l.goal} ${weightOf(goal)}',
                        () => changeWeightGoal(context),
                      ),
                      TopIcon(
                        'list',
                        l.weightLog,
                        () => open(context, const WeightLogScreen()),
                      ),
                    ],
                  ),
                ),
                if (points.isNotEmpty) ...[
                  SizedBox(
                    height: max(134, MediaQuery.sizeOf(context).height * 0.18),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.2,
                          child: FittedWords(
                            title: '${weightOf(points[at].$2)} ${l.kg}',
                            note: weightNote(l, points, _at),
                            size: 84,
                            arabic: l.isArabic,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final (i, (days, label)) in [
                          (30, l.month1),
                          (91, l.months3),
                          (182, l.months6),
                          (null, l.allTime),
                        ].indexed) ...[
                          if (i > 0) const SizedBox(width: 3),
                          Expanded(
                            child: Choice(
                              label: label,
                              selected: _range == days,
                              onTap: () => setState(() {
                                _range = days;
                                _at = null;
                              }),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Panel.rows(
                      children: [
                        ItemRow(
                          title: l.livePlan,
                          subtitle: l.livePlanNote,
                          trailing: context.watch<PlusService>().locked
                              ? const PlusMark()
                              : null,
                          onTap: () => open(context, const PlanScreen()),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Hill(
                      key: ValueKey(_range),
                      points: points,
                      goal: goal,
                      low: _foot + bottom,
                      onPick: (i) => setState(() => _at = i),
                    ),
                  ),
                ] else if (weight != null)
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: SizedBox(
                      height: 180,
                      child: FittedWords(
                        title: l.noWeight,
                        note: l.noWeightNote,
                        size: 58,
                        arabic: l.isArabic,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Foot(World.calm, paint: false, [
          for (final (label, flex, onTap) in [
            (l.logWeight, 2, () => logWeight(context)),
            (l.body, 1, () => open(context, const BodyScreen())),
          ])
            Expanded(
              flex: flex,
              child: BigButton(
                label,
                quiet: points.isNotEmpty,
                color: World.calm.field,
                onPressed: onTap,
              ),
            ),
        ]),
      ),
    );
  }
}

/// Every weight that was logged, newest first.
class WeightLogScreen extends StatefulWidget {
  const WeightLogScreen({super.key});

  @override
  State<WeightLogScreen> createState() => _WeightLogScreenState();
}

class _WeightLogScreenState extends State<WeightLogScreen> with _Weights {
  Future<void> _remove(AppLocalizations l, String day, double kg) async {
    // Gone at once: the row that was swiped may not be drawn again.
    setState(() => weight = {...?weight}..remove(day));
    final undo = await context.read<FitnessProvider>().removeWeight(
      DateTime.parse(day),
    );
    if (!mounted) return;
    showMessage(context, l.removed('${weightOf(kg)} ${l.kg}'), onUndo: undo);
  }

  Future<void> _another() async {
    final now = addDays(DateTime.now(), 0);
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    await logWeight(context, date: date, value: weight?[dateKey(date)]);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final days = weight?.entries.toList().reversed.toList() ?? const [];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.calm.field,
        body: InWorld(
          World.calm,
          child: SafeArea(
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
                      TopTitle(l.weightLog),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: days.length,
                    itemBuilder: (context, i) {
                      final MapEntry(key: day, value: kg) = days[i];
                      final date = DateTime.parse(day);
                      final words = '${weightOf(kg)} ${l.kg}';
                      return Padding(
                        key: ValueKey(day),
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Material(
                          color: World.calm.raised,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(i == 0 ? 26 : 8),
                            bottom: Radius.circular(
                              i == days.length - 1 ? 26 : 8,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          textStyle: DefaultTextStyle.of(context).style,
                          child: Semantics(
                            customSemanticsActions: {
                              CustomSemanticsAction(label: l.delete): () =>
                                  _remove(l, day, kg),
                            },
                            child: Dismissible(
                              key: ValueKey(day),
                              direction: DismissDirection.endToStart,
                              background: const DeleteBackground(),
                              onDismissed: (_) => _remove(l, day, kg),
                              child: ItemRow(
                                title: date.year == DateTime.now().year
                                    ? l.shortMonthDay(date)
                                    : '${l.shortMonthDay(date)} ${date.year}',
                                value: words,
                                onTap: () =>
                                    logWeight(context, date: date, value: kg),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Foot(World.calm, [
          Expanded(child: BigButton(l.anotherDay, onPressed: _another)),
        ]),
      ),
    );
  }
}
