import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../utils/dates.dart';
import '../../utils/habit_icons.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../recipes/recipe_bits.dart';
import '../today/ask_card.dart';
import 'habit_editor_screen.dart';
import 'habit_grid_screen.dart';
import 'habit_scene.dart';

/// One habit: how the last month went, five weeks at a time, and what can be
/// done with it.
class HabitScreen extends StatefulWidget {
  final String id;

  const HabitScreen(this.id, {super.key});

  @override
  State<HabitScreen> createState() => _HabitScreenState();
}

class _HabitScreenState extends State<HabitScreen> {
  /// How many times five weeks back.
  int _page = 0;

  /// The habit is on its way out, so the screen keeps what it showed.
  Habit? _leaving;

  Future<void> _fix(Habit habit, DateTime date) async {
    final l = AppLocalizations.of(context);
    final was = context.read<HabitProvider>().progressOn(habit, date);
    final day = l.shortDate(date);
    if (habit.target <= 1) {
      return logHabit(context, habit, date, was > 0 ? 0 : 1, when: day);
    }
    var amount = was > 0 ? was : habit.target;
    final world = habitWorld(habit);
    final entered = await showSheet<int>(
      context,
      Builder(
        builder: (sheet) => Column(
          children: [
            Wheel(
              min: 0,
              max: habit.target.toDouble(),
              step: 1,
              every: max(1, habit.target ~/ 4),
              value: amount.toDouble(),
              unit: l.unitWord(habit.target, habit.unit),
              label: l.amountLabel,
              onChanged: (v) => amount = v.round(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: BigButton(
                    l.notDoneShort,
                    quiet: true,
                    onPressed: () => Navigator.pop(sheet, 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: BigButton(
                    l.save,
                    onPressed: () => Navigator.pop(sheet, amount),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      title: day,
      world: world,
    );
    if (entered != null && mounted) {
      await logHabit(context, habit, date, entered, when: day);
    }
  }

  Future<void> _archive(Habit habit) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<HabitProvider>();
    setState(() => _leaving = habit);
    await provider.saveHabit(habit.copyWith(archived: true));
    if (!mounted) return;
    showMessage(
      context,
      l.habitArchived(habit.name),
      onUndo: () => provider.saveHabit(habit),
    );
    Navigator.pop(context);
  }

  Future<void> _delete(Habit habit) async {
    final l = AppLocalizations.of(context);
    final provider = context.read<HabitProvider>();
    final delete = await showSheet<bool>(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                l.deleteHabitNote,
                style: const TextStyle(fontSize: 20, height: 1.35),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: BigButton(
                    habit.archived ? l.cancel : l.archive,
                    quiet: true,
                    color: World.night.deeper,
                    onPressed: () =>
                        Navigator.pop(sheet, habit.archived ? null : false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: BigButton(
                    l.delete,
                    onPressed: () => Navigator.pop(sheet, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      title: l.confirmDeleteHabit(habit.name),
    );
    if (delete == null || !mounted) return;
    if (!delete) return _archive(habit);
    setState(() => _leaving = habit);
    await provider.removeHabit(habit.id);
    if (mounted) Navigator.pop(context);
  }

  void _edit(Habit habit, [HabitPage page = HabitPage.look]) =>
      open(context, HabitEditorScreen(habit: habit, page: page));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = context.watch<HabitProvider>();
    final habit =
        _leaving ??
        [
          ...provider.habits,
          ...provider.archivedHabits,
        ].where((h) => h.id == widget.id).firstOrNull;
    if (habit == null) return const Scaffold();
    final world = habitWorld(habit);
    final today = provider.today;
    final progress = provider.progressOn(habit, today);
    final done = progress >= habit.target;
    final below = max(16.0, MediaQuery.paddingOf(context).bottom);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        bottomNavigationBar: InWorld(
          world,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, below),
            child: habit.archived
                ? BigButton(
                    l.restore,
                    onPressed: () =>
                        provider.saveHabit(habit.copyWith(archived: false)),
                  )
                : done
                ? InWorld(
                    World.done,
                    paint: false,
                    child: BigButton(
                      l.doneToday,
                      quiet: true,
                      color: World.done.field,
                      onPressed: () => logHabit(context, habit, today, 0),
                    ),
                  )
                : BigButton(
                    l.didItToday,
                    onPressed: () =>
                        logHabit(context, habit, today, habit.target),
                  ),
          ),
        ),
        body: InWorld(
          world,
          child: SafeArea(
            bottom: false,
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TopIcon(
                        'back',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.pop(context),
                      ),
                      TopIcon('edit', l.editHabit, () => _edit(habit)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 150),
                    child: FittedWords(
                      title: habit.name,
                      note: habitPlan(l, habit),
                      size: l.isArabic ? 54 : 68,
                      arabic: l.isArabic,
                    ),
                  ),
                ),
                _month(l, provider, habit, done),
                _calendar(l, provider, habit, world, today),
                _facts(l, provider, habit),
                _ends(l, provider, habit, world),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _month(
    AppLocalizations l,
    HabitProvider provider,
    Habit habit,
    bool done,
  ) {
    final month = provider.lastMonth(habit);
    return SizedBox(
      height: 262,
      child: Stack(
        children: [
          Positioned.fill(
            child: HabitScene(
              habit,
              x: 288,
              flip: true,
              lit: done,
              cheer: done,
            ),
          ),
          PositionedDirectional(
            start: 20,
            bottom: 62,
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    month.of == 0 ? l.newWord : '${month.done}',
                    style: TextStyle(
                      fontSize: month.of == 0 ? 54 : 108,
                      height: l.isArabic && month.of == 0 ? 1.2 : 0.9,
                      letterSpacing: month.of == 0 ? 0 : -5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (month.of > 0)
                    Text(
                      l.ofTheLast(month.of),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendar(
    AppLocalizations l,
    HabitProvider provider,
    Habit habit,
    World world,
    DateTime today,
  ) {
    final first = addDays(sundayOf(today), -28 - 35 * _page);
    final last = _page == 0 ? today : addDays(first, 34);
    return ColoredBox(
      color: world.deep,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                TopIcon('back', l.earlier, () => setState(() => _page++)),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l.fromTo(l.longDate(first), l.longDate(last)),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Visibility.maintain(
                  visible: _page > 0,
                  child: TopIcon(
                    'chevron',
                    l.laterDays,
                    () => setState(() => _page = max(0, _page - 1)),
                  ),
                ),
              ],
            ),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final name in l.weekdaysShort)
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            for (var week = 0; week < 5; week++)
              Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: _day(
                        l,
                        provider,
                        habit,
                        world,
                        addDays(first, week * 7 + d),
                        today,
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Text(l.forgotADay, style: const TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }

  Widget _day(
    AppLocalizations l,
    HabitProvider provider,
    Habit habit,
    World world,
    DateTime date,
    DateTime today,
  ) {
    if (date.isAfter(today)) return const SizedBox(height: 53);
    final share = provider.progressOn(habit, date) / habit.target;
    final planned = habit.isDueOn(date);
    final full = share >= 1;
    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: Pressable(
        label:
            '${l.longDate(date)}: '
            '${full
                ? l.doneWord
                : share > 0
                ? l.amountOf(provider.progressOn(habit, date), habit.target, habit.unit)
                : planned
                ? l.notDoneWord
                : l.freeDay}',
        radius: 12,
        onTap: () => _fix(habit, date),
        child: Container(
          height: 50,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: full
                ? world.ink
                : planned || share > 0
                ? world.field
                : null,
            borderRadius: BorderRadius.circular(12),
            border: isSameDay(date, today)
                ? Border.all(color: world.ink, width: 3)
                : null,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (share > 0 && !full)
                FractionallySizedBox(
                  alignment: Alignment.bottomCenter,
                  heightFactor: share,
                  child: ColoredBox(
                    color: world == World.calm ? world.deep : world.light,
                  ),
                ),
              Center(
                child: Text(
                  '${date.day}',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: full ? world.field : world.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _facts(AppLocalizations l, HabitProvider provider, Habit habit) {
    final unit = habit.isWeekly ? 'week' : 'day';
    Widget fact(int n, String what) => Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.amount(n, unit),
              style: const TextStyle(
                fontSize: 30,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(what, style: const TextStyle(fontSize: 18, height: 1.25)),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          fact(provider.streaks[habit.id] ?? 0, l.inARowNow),
          const SizedBox(width: 16),
          fact(provider.longestStreakOf(habit), l.longestYet),
        ],
      ),
    );
  }

  Widget _ends(
    AppLocalizations l,
    HabitProvider provider,
    Habit habit,
    World world,
  ) {
    final at = habit.reminderMinutes;
    void remind(bool on) {
      if (on) return _edit(habit, HabitPage.when);
      provider.saveHabit(habit.copyWith(reminderMinutes: () => null));
      showMessage(
        context,
        l.noReminder,
        onUndo: () => provider.saveHabit(habit),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          Panel.rows(
            children: [
              ItemRow(
                title: l.remindMe,
                subtitle: at == null ? l.noReminder : reminderTime(at),
                onTap: () => _edit(habit, HabitPage.when),
                trailing: Switch(
                  value: at != null,
                  thumbColor: WidgetStatePropertyAll(
                    at == null ? world.ink : world.field,
                  ),
                  trackColor: WidgetStatePropertyAll(
                    at == null ? world.field : world.ink,
                  ),
                  trackOutlineColor: WidgetStatePropertyAll(world.ink),
                  onChanged: remind,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!habit.archived) ...[
                Expanded(
                  child: BigButton(
                    l.archive,
                    quiet: true,
                    small: true,
                    onPressed: () => _archive(habit),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: BigButton(
                  l.delete,
                  quiet: true,
                  small: true,
                  onPressed: () => _delete(habit),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
