import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../figure/figure.dart';
import '../../figure/lifts.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../providers/workout_provider.dart';
import '../../services/plus_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import 'workout_bits.dart';

/// Three questions, and the week they make.
class NewProgramScreen extends StatefulWidget {
  const NewProgramScreen({super.key});

  @override
  State<NewProgramScreen> createState() => _NewProgramScreenState();
}

class _NewProgramScreenState extends State<NewProgramScreen> {
  int _step = 0;

  /// The one over the whole body is everyone's.
  static const _free = TrainingSplit.full;
  TrainingSplit _split = PlusService.instance.locked
      ? _free
      : TrainingSplit.ppl;
  late int _count = _split.days;
  Kit _kit = Kit.gym;
  late Program _program;

  void _back() => _step == 0 ? Navigator.pop(context) : setState(() => _step--);

  Future<void> _next() async {
    if (_step < 3) {
      setState(() {
        _step++;
        if (_step == 3) _program = Program.make(_split, _count, _kit);
      });
      return;
    }
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    final before = provider.program;
    await provider.saveProgram(_program);
    if (!mounted) return;
    showMessage(
      context,
      l.programSaved,
      onUndo: before == null ? null : () => provider.saveProgram(before),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = _step == 1 ? World.move : World.night;
    final (title, body) = switch (_step) {
      0 => (l.howSplit, _splits(l)),
      1 => (l.howManyDays, _days(l)),
      2 => (l.whatKit, _kits(l)),
      _ => (l.yourWeek, _week(l)),
    };
    final ready = _step < 3 || _program.days.any((d) => d != DayKind.rest);
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: world.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: world.field,
          bottomNavigationBar: Foot(world, [
            Expanded(
              child: Opacity(
                opacity: ready ? 1 : 0.5,
                child: BigButton(
                  _step < 3 ? l.next : l.useProgram,
                  quiet: world.isDark,
                  color: World.done.field,
                  ink: world.isDark ? World.done.ink : null,
                  onPressed: ready ? _next : null,
                ),
              ),
            ),
          ]),
          body: InWorld(
            world,
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        TopIcon(
                          _step == 0 ? 'close' : 'back',
                          _step == 0
                              ? MaterialLocalizations.of(
                                  context,
                                ).closeButtonTooltip
                              : l.stepBack,
                          _back,
                        ),
                        const SizedBox(width: 4),
                        TopTitle(
                          _step < 3
                              ? l.questionOf(_step + 1, 3)
                              : l.splitName(_split),
                        ),
                        const SizedBox(width: 12),
                      ],
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: LayoutBuilder(
                        key: ValueKey(_step),
                        builder: (context, box) => SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: box.maxHeight - 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    6,
                                    8,
                                    18,
                                  ),
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      title,
                                      textScaler: MediaQuery.textScalerOf(
                                        context,
                                      ).clamp(maxScaleFactor: 1.2),
                                      style: askStyle(l, 44),
                                    ),
                                  ),
                                ),
                                body,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One answer of a list: pink once it is chosen.
  Widget _card({
    required int i,
    required int of,
    required bool chosen,
    required String title,
    required String note,
    required Widget picture,
    required VoidCallback onTap,
    bool locked = false,
  }) {
    final world = chosen ? World.move : World.night;
    final radius = BorderRadius.vertical(
      top: Radius.circular(i == 0 ? 30 : 8),
      bottom: Radius.circular(i == of - 1 ? 30 : 8),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Semantics(
        button: true,
        selected: chosen,
        child: InWorld(
          world,
          paint: false,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: chosen ? world.field : world.raised,
              borderRadius: radius,
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 96),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      10,
                      14,
                      10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: DefaultTextStyle.merge(
                            style: TextStyle(color: world.ink),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  note,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    height: 1.2,
                                  ),
                                ),
                                if (locked)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: PlusMark(),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        picture,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _splits(AppLocalizations l) {
    final lists = Program.suggested(Kit.gym);
    final locked = context.watch<PlusService>().locked;
    return Column(
      children: [
        for (final (i, split) in TrainingSplit.values.indexed)
          _card(
            i: i,
            of: TrainingSplit.values.length,
            chosen: _split == split,
            title: l.splitName(split),
            note: l.splitNote(split),
            locked: locked && split != _free,
            picture: split.turns.isEmpty
                ? const ObjectArt('pen', size: 64)
                : Row(
                    children: [
                      for (final day in split.turns)
                        _small(lists[day]!, height: 78),
                    ],
                  ),
            onTap: () {
              if (split != _free && needsPlus(context)) return;
              setState(() {
                _split = split;
                _count = split.days;
              });
            },
          ),
      ],
    );
  }

  Widget _small(List<PlanItem> items, {required double height}) {
    final levels = levelsOf([for (final i in items) i.exercise]);
    return BodyMap(levels, side: sideOf(levels), height: height);
  }

  Widget _days(AppLocalizations l) => Column(
    children: [
      Semantics(
        liveRegion: true,
        child: FittedBox(
          child: Text(
            '$_count',
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              fontSize: 250,
              height: 1.05,
              letterSpacing: -12,
              fontWeight: FontWeight.w800,
              fontFeatures: tabularFigures,
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var d = 0; d < 7; d++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 28,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Program.spread[_count]!.contains(d)
                      ? World.move.ink
                      : World.move.deep,
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 32),
      Row(
        children: [
          for (var n = 2; n <= 6; n++)
            Expanded(
              child: Pressable(
                selected: n == _count,
                radius: 8,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _count = n);
                },
                child: Container(
                  height: 76,
                  margin: EdgeInsetsDirectional.only(start: n == 2 ? 0 : 3),
                  decoration: BoxDecoration(
                    color: n == _count ? World.move.ink : World.move.deep,
                    borderRadius: BorderRadiusDirectional.horizontal(
                      start: Radius.circular(n == 2 ? 28 : 8),
                      end: Radius.circular(n == 6 ? 28 : 8),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$n',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: n == _count ? World.move.field : World.move.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );

  Widget _kits(AppLocalizations l) => Column(
    children: [
      for (final (i, kit) in Kit.values.indexed)
        _card(
          i: i,
          of: Kit.values.length,
          chosen: _kit == kit,
          title: l.kitName(kit),
          note: l.kitNote(kit),
          picture: LiftPicture(
            lifts[switch (kit) {
              Kit.gym => 'squat',
              Kit.dumbbells => 'lunge',
              Kit.home => 'push_up',
            }]!,
            size: 124,
          ),
          onTap: () => setState(() => _kit = kit),
        ),
    ],
  );

  Widget _week(AppLocalizations l) {
    final kinds = _split.kinds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
          child: Text(
            l.tapDayToChange,
            style: TextStyle(fontSize: 20, color: World.night.quiet),
          ),
        ),
        for (final (d, day) in _program.days.indexed) _dayRow(l, d, day, kinds),
      ],
    );
  }

  Widget _dayRow(AppLocalizations l, int d, DayKind day, List<DayKind> kinds) {
    final on = day != DayKind.rest;
    final world = on ? World.move : World.night;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: InWorld(
        world,
        paint: false,
        child: Material(
          color: on ? world.field : world.raised,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(d == 0 ? 26 : 8),
            bottom: Radius.circular(d == 6 ? 26 : 8),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(
                () => _program = _program.copyWith(
                  days: [
                    for (final (i, was) in _program.days.indexed)
                      i == d
                          ? kinds[(kinds.indexOf(was) + 1) % kinds.length]
                          : was,
                  ],
                ),
              );
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 66),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 12, 4),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: world.ink, fontSize: 21, height: 1.2),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(l.weekdays[d]),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.dayName(day),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      SizedBox(
                        width: 42,
                        height: 58,
                        child: on
                            ? _small(_program.listOf(day), height: 58)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
